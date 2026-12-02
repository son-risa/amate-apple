import AmateCore
import Foundation
import Observation

/// Build settings that name the rust-idp the app signs in to (see Configuration.xcconfig).
struct AppConfig {
  let issuer: URL
  let clientID: String
  let redirectURI: URL

  init(issuer: URL, clientID: String, redirectURI: URL) {
    self.issuer = issuer
    self.clientID = clientID
    self.redirectURI = redirectURI
  }

  init?(bundle: Bundle) {
    guard let issuer = (bundle.object(forInfoDictionaryKey: "AmateIssuer") as? String).flatMap(URL.init),
      let clientID = bundle.object(forInfoDictionaryKey: "AmateClientID") as? String, !clientID.isEmpty,
      let redirect = (bundle.object(forInfoDictionaryKey: "AmateRedirectURI") as? String).flatMap(URL.init),
      issuer.scheme == "https", redirect.scheme == "https"
    else { return nil }
    self.issuer = issuer
    self.clientID = clientID
    self.redirectURI = redirect
  }
}

enum AppTab: Hashable {
  case approvals
  case workspace
}

/// A request opened from the list, with the deadline it had then: the list may drop it meanwhile.
struct OpenedRequest: Hashable {
  let item: PendingApproval
  let deadline: Date?
}

@MainActor
@Observable
final class ApprovalModel {
  enum Phase: Equatable {
    case notConfigured
    case signedOut
    case signingIn
    case signedIn
  }

  static let scope = "openid offline_access \(approvalScope)"

  private(set) var phase: Phase
  private(set) var message: LocalizedStringResource?
  private(set) var approvals: [PendingApproval] = []
  /// When each listed request expires, counted from when the list arrived.
  private(set) var deadlines: [String: Date] = [:]
  /// False until the list loads and after it fails to, so a stale or empty list is not shown as current.
  private(set) var listLoaded = false
  /// Why the list could not be loaded; kept apart from `message` so a later load clears only this.
  private(set) var listError: LocalizedStringResource?
  /// The request being approved or rejected; the others wait until it is done.
  private(set) var answering: String?
  var tab = AppTab.approvals
  /// The requests open on the Approvals tab; a notification replaces it with its request.
  var path: [OpenedRequest] = []

  private let config: AppConfig?
  private let vault = TokenVault()
  private let authentication = IdPWebAuthentication()
  private let passkey = Passkey()
  private let transport: any HTTPTransport
  private var discovery: Discovery?
  private var session: TokenSession?
  /// Bumped by sign-out so work that finishes afterwards is thrown away.
  private var generation = 0
  /// Numbers each list load; only the latest one is applied.
  private var loads = 0
  private var pushRegistration = PushTokenRegistration()
  /// Run at the end of each sign-out; set when Firebase is configured.
  var onSignOut: (() -> Void)?

  init(config: AppConfig? = AppConfig(bundle: .main), transport: any HTTPTransport = URLSessionTransport()) {
    self.config = config
    self.transport = transport
    if config == nil {
      phase = .notConfigured
    } else {
      phase = vault.read()?.canApprove == true ? .signedIn : .signedOut
    }
  }

  func signIn() async {
    guard let config, phase == .signedOut else { return }
    let generation = self.generation
    phase = .signingIn
    message = nil
    do {
      let discovery = try await currentDiscovery(config)
      let request = try AuthorizationRequest.make(
        discovery: discovery, clientID: config.clientID, redirectURI: config.redirectURI,
        scope: Self.scope)
      let callback = try await authentication.open(request.url, callback: config.redirectURI)
      let code = try request.code(from: callback)
      let tokens = try await TokenClient(
        discovery: discovery, clientID: config.clientID, transport: transport
      ).exchange(code: code, for: request, key: DPoPKey())
      guard generation == self.generation else { return }
      try vault.write(tokens)
      session = nil
      phase = .signedIn
    } catch {
      guard generation == self.generation else { return }
      phase = .signedOut
      if !Self.isCancellation(error) {
        message = Self.describe(error)
      }
    }
  }

  func signOut() {
    generation += 1
    authentication.cancel()
    let pushToken = pushRegistration.latest
    pushRegistration.signedOut()
    if let config, let tokens = vault.read() {
      // Best effort: the tokens are gone from this device either way.
      Task { [transport] in
        guard let discovery = try? await self.currentDiscovery(config) else { return }
        await TokenClient(discovery: discovery, clientID: config.clientID, transport: transport).signOut(
          tokens, unregistering: pushToken, from: ApprovalClient(discovery: discovery, transport: transport))
      }
    }
    vault.delete()
    session = nil
    path = []
    approvals = []
    deadlines = [:]
    listLoaded = false
    listError = nil
    answering = nil
    message = nil
    if config != nil {
      phase = .signedOut
    }
    // When the session was ended for us, DELETE above is refused for want of a working token
    // and rust-idp keeps the registration; dropping the FCM token stops the notices anyway.
    onSignOut?()
  }

  /// Returns what this load fetched even when a newer load started meanwhile and the list shows
  /// that one instead; nil when it failed or the user signed out.
  @discardableResult
  func loadApprovals() async -> (items: [PendingApproval], received: Date)? {
    loads += 1
    let load = loads
    let outcome = await run { client, session in
      (try await session.withTokens { try await client.pending($0) }, Date.now)
    }
    switch outcome {
    case .applied(let (items, received)):
      // A slower, older load must not overwrite a newer list.
      if load == loads {
        approvals = items
        deadlines = Dictionary(
          items.compactMap { item in item.deadline(receivedAt: received).map { (item.id, $0) } },
          uniquingKeysWith: { first, _ in first })
        listLoaded = true
        listError = nil
      }
      return (items, received)
    case .failed(let error):
      if load == loads {
        approvals = []
        deadlines = [:]
        listLoaded = false
        listError = Self.describe(error, otherwise: "Could not load the requests. Pull down to try again.")
      }
      return nil
    case .canceled:
      return nil
    }
  }

  /// FCM gave this device a token, or a new one.
  func pushTokenReceived(_ token: String) async {
    pushRegistration.received(token)
    await registerDevice()
  }

  /// Sends rust-idp the device's latest FCM token unless it has it already.
  func registerDevice() async {
    guard phase == .signedIn else { return }
    while let token = pushRegistration.next() {
      let generation = self.generation
      let outcome = await run { client, session in
        try await session.withTokens { try await client.registerDevice(token, $0) }
      }
      // Sign-out has already forgotten what was sent.
      guard generation == self.generation else { return }
      let registered = if case .applied = outcome { true } else { false }
      pushRegistration.finished(token, registered: registered)
      // Tried again when the app next comes to the front.
      guard registered else { return }
    }
  }

  /// The person tapped the notice of a request: open it from a fresh list, which also tells
  /// whether it is still waiting. Decided on this load's own answer: the poll and the reload on
  /// coming to the front start loads at the same moment, and the list shows only the newest.
  func open(requestID: String) async {
    tab = .approvals
    guard phase == .signedIn else { return }
    path = []
    guard let (items, received) = await loadApprovals() else { return }
    if let item = items.first(where: { $0.id == requestID }) {
      path = [OpenedRequest(item: item, deadline: item.deadline(receivedAt: received))]
    } else {
      message = "This request is no longer waiting. It expired or was answered elsewhere."
    }
  }

  enum Answer {
    case done
    /// The server no longer waits for an answer: the request expired or was already handled.
    case gone
    case notDone
  }

  func approve(_ item: PendingApproval) async -> Answer {
    await answer(item) { client, session in
      let options = try await session.withTokens { try await client.passkeyOptions(for: item.id, $0) }
      try await client.approve(item.id, with: try await self.passkey.assert(options))
    }
  }

  func reject(_ item: PendingApproval) async -> Answer {
    await answer(item) { client, session in
      try await session.withTokens { try await client.reject(item.id, $0) }
    }
  }

  private func answer(
    _ item: PendingApproval,
    _ work: @escaping @MainActor (ApprovalClient, TokenSession) async throws -> Void
  ) async -> Answer {
    guard answering == nil else { return .notDone }
    answering = item.id
    message = nil
    let generation = self.generation
    let outcome = await run { client, session in
      try await work(client, session)
    }
    guard generation == self.generation else { return .notDone }
    answering = nil
    let answer: Answer
    switch outcome {
    case .applied:
      answer = .done
    case .canceled:
      answer = .notDone
    case .failed(let error):
      message = Self.describe(error, otherwise: "Something went wrong. Try again.")
      if case AmateError.badStatus(let status, _) = error, status == 404 || status == 409 {
        answer = .gone
      } else {
        answer = .notDone
      }
    }
    await loadApprovals()
    return answer
  }

  private enum Outcome<Value> {
    /// The user is still signed in; the caller applies the value before its next suspension.
    case applied(Value)
    /// Canceled, signed out meanwhile, or the login ended (which already says so).
    case canceled
    case failed(any Error)
  }

  /// Runs `work` with fresh tokens; its value is handed back only if the user did not sign out meanwhile.
  private func run<Value>(
    _ work: @MainActor (ApprovalClient, TokenSession) async throws -> Value
  ) async -> Outcome<Value> {
    guard let config, phase == .signedIn else { return .canceled }
    let generation = self.generation
    do {
      let discovery = try await currentDiscovery(config)
      let session = try currentSession(config, discovery)
      let value = try await work(ApprovalClient(discovery: discovery, transport: transport), session)
      guard generation == self.generation else { return .canceled }
      return .applied(value)
    } catch {
      guard generation == self.generation, !Self.isCancellation(error) else { return .canceled }
      if TokenSession.endsSession(error) {
        signOut()
        message = "Your login has ended. Continue with your passkey again."
        return .canceled
      }
      return .failed(error)
    }
  }

  /// URLSession reports a canceled task as URLError.cancelled, not CancellationError: leaving the
  /// list for a request's screen cancels the list's polling mid-request.
  static func isCancellation(_ error: any Error) -> Bool {
    error is CancellationError || (error as? URLError)?.code == .cancelled
  }

  private func currentDiscovery(_ config: AppConfig) async throws -> Discovery {
    if let discovery { return discovery }
    let fetched = try await Discovery.fetch(issuer: config.issuer, transport: transport)
    discovery = fetched
    return fetched
  }

  private func currentSession(_ config: AppConfig, _ discovery: Discovery) throws -> TokenSession {
    if let session { return session }
    guard let tokens = vault.read(), tokens.canApprove else { throw AmateError.badStatus(401, nil) }
    let generation = self.generation
    let created = TokenSession(
      tokens: tokens,
      client: TokenClient(discovery: discovery, clientID: config.clientID, transport: transport),
      save: { [weak self] in try await self?.keep($0, from: generation) })
    session = created
    return created
  }

  /// A refresh that finishes after sign-out must not put tokens back in the keychain.
  private func keep(_ tokens: Tokens, from generation: Int) throws {
    guard generation == self.generation else { throw CancellationError() }
    try vault.write(tokens)
  }

  /// Server text is never shown as is; each case has its own translated message.
  static func describe(
    _ error: any Error, otherwise: LocalizedStringResource = "Could not log in."
  ) -> LocalizedStringResource {
    switch error {
    case AmateError.authorizationDenied:
      "Login was declined."
    case AmateError.missingApprovalScope:
      "This account is not allowed to approve requests. Ask your administrator."
    case AmateError.badStatus(403, _):
      "This device cannot approve requests."
    case AmateError.accountDisabled:
      "This account is disabled."
    case AmateError.badStatus(503, _):
      "The login server is temporarily unavailable. Try again later."
    case AmateError.badStatus(404, _):
      "This request has expired."
    case AmateError.badStatus(409, _):
      "This request was already handled."
    case AmateError.noPasskey:
      "No passkey is registered for this account."
    case AmateError.passkeyRejected:
      "The passkey could not be verified."
    case PasskeyError.canceled:
      "The passkey step was canceled. To approve, tap Approve again. If you do not recognize this request, tap Reject."
    case AmateError.invalidCallback, AmateError.invalidDiscovery, AmateError.invalidResponse,
      AmateError.unsupportedTokenType:
      "Could not verify the login response."
    case is URLError:
      "Could not connect. Check your network."
    case WebAuthenticationError.busy:
      "Finish the current login first."
    case WebAuthenticationError.couldNotOpen, WebAuthenticationError.closedAtOnce:
      "Could not open the login page."
    case WebAuthenticationError.failed(let code):
      "Could not open the login page (code \(code))."
    default:
      otherwise
    }
  }
}
