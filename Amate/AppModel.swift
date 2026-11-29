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
final class AppModel {
  enum Phase: Equatable {
    case notConfigured
    case signedOut
    case signingIn
    case signedIn
  }

  static let scope = "openid offline_access \(approvalScope)"

  private(set) var phase: Phase
  private(set) var message: LocalizedStringResource?

  private let config: AppConfig?
  private let vault = TokenVault()
  private let authentication = WebAuthentication()
  private let transport = URLSessionTransport()
  /// Bumped by sign-out so a sign-in that finishes afterwards is thrown away.
  private var generation = 0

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
      let discovery = try await Discovery.fetch(issuer: config.issuer, transport: transport)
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
      phase = .signedIn
    } catch {
      guard generation == self.generation else { return }
      phase = .signedOut
      if !(error is CancellationError) {
        message = Self.describe(error)
      }
    }
  }

  func signOut() {
    generation += 1
    authentication.cancel()
    vault.delete()
    message = nil
    if config != nil {
      phase = .signedOut
    }
  }

  /// Server text is never shown as is; each case has its own translated message.
  static func describe(_ error: any Error) -> LocalizedStringResource {
    switch error {
    case AmateError.authorizationDenied:
      "Sign-in was declined."
    case AmateError.missingApprovalScope:
      "This account is not allowed to approve requests. Ask your administrator."
    case AmateError.badStatus(503, _):
      "The sign-in server is temporarily unavailable. Try again later."
    case AmateError.invalidCallback, AmateError.invalidDiscovery, AmateError.invalidResponse,
      AmateError.unsupportedTokenType:
      "Could not verify the sign-in response."
    case is URLError:
      "Could not connect. Check your network."
    case WebAuthenticationError.busy:
      "Finish the current sign-in first."
    default:
      "Could not sign in."
    }
  }
}
