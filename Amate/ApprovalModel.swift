import AmateCore
import Foundation
import Observation

/// Build settings that name the rust-idp the app signs in to (see Configuration.xcconfig).
struct AppConfig {
  let issuer: URL
  let clientID: String
  let redirectURI: URL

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

  private let config: AppConfig?
  private let vault = TokenVault()
  private let authentication = IdPWebAuthentication()
  private let passkey = Passkey()
  private let transport = URLSessionTransport()
  private var discovery: Discovery?
  private var session: TokenSession?
  /// Bumped by sign-out so work that finishes afterwards is thrown away.
  private var generation = 0
  /// Numbers each list load; only the latest one is applied.
  private var loads = 0

  init() {
    config = AppConfig(bundle: .main)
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
    if let config, let tokens = vault.read() {
      // Best effort: the tokens are gone from this device either way.
      Task { [transport] in
        guard let discovery = try? await self.currentDiscovery(config) else { return }
        try? await TokenClient(discovery: discovery, clientID: config.clientID, transport: transport).revoke(tokens)
      }
    }
    vault.delete()
    session = nil
    approvals = []
    deadlines = [:]
    listLoaded = false
    listError = nil
    answering = nil
    message = nil
    if config != nil {
      phase = .signedOut
    }
  }

  func loadApprovals() async {
    loads += 1
    let load = loads
    let outcome = await run { client, session in
      let items = try await client.pending(try await session.current())
      let received = Date.now
      return {
        // A slower, older load must not overwrite a newer list.
        guard load == self.loads else { return }
        self.approvals = items
        self.deadlines = Dictionary(
          items.compactMap { item in item.deadline(receivedAt: received).map { (item.id, $0) } },
          uniquingKeysWith: { first, _ in first })
        self.listLoaded = true
        self.listError = nil
      }
    }
    guard load == loads, case .failed(let error) = outcome else { return }
    approvals = []
    deadlines = [:]
    listLoaded = false
    listError = Self.describe(error, otherwise: "Could not load the requests. Pull down to try again.")
  }

  enum Answer {
    case done
    /// The server no longer waits for an answer: the request expired or was already handled.
    case gone
    case notDone
  }

  func approve(_ item: PendingApproval) async -> Answer {
    await answer(item) { client, session in
      let options = try await client.passkeyOptions(for: item.id, try await session.current())
      try await client.approve(item.id, with: try await self.passkey.assert(options))
    }
  }

  func reject(_ item: PendingApproval) async -> Answer {
    await answer(item) { client, session in
      try await client.reject(item.id, try await session.current())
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
      return {}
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

  private enum Outcome {
    case applied
    /// Canceled, signed out meanwhile, or the login ended (which already says so).
    case canceled
    case failed(any Error)
  }

  /// Runs `work` with fresh tokens and applies its result unless the user signed out meanwhile.
  private func run(
    _ work: @MainActor (ApprovalClient, TokenSession) async throws -> @MainActor () -> Void
  ) async -> Outcome {
    guard let config, phase == .signedIn else { return .canceled }
    let generation = self.generation
    do {
      let discovery = try await currentDiscovery(config)
      let session = try currentSession(config, discovery)
      let apply = try await work(ApprovalClient(discovery: discovery, transport: transport), session)
      guard generation == self.generation else { return .canceled }
      apply()
      return .applied
    } catch {
      guard generation == self.generation, !Self.isCancellation(error) else { return .canceled }
      if Self.endsSession(error) {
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

  /// The tokens no longer work: refresh was refused, or the server turned the access token away.
  static func endsSession(_ error: any Error) -> Bool {
    switch error {
    case AmateError.badStatus(401, _), AmateError.badStatus(403, _),
      AmateError.badStatus(400, "invalid_grant"), AmateError.missingApprovalScope:
      true
    default:
      false
    }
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
