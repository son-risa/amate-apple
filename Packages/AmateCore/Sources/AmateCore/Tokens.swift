import Foundation

public let approvalScope = "ciba:approve"

public struct Tokens: Codable, Sendable, Equatable {
  public let accessToken: String
  public let refreshToken: String?
  public let expiresAt: Date
  public let scope: Set<String>
  /// The key the access and refresh tokens are bound to.
  public let key: DPoPKey

  public init(accessToken: String, refreshToken: String?, expiresAt: Date, scope: Set<String>, key: DPoPKey) {
    self.accessToken = accessToken
    self.refreshToken = refreshToken
    self.expiresAt = expiresAt
    self.scope = scope
    self.key = key
  }

  public var canApprove: Bool { scope.contains(approvalScope) }
}

private struct TokenResponse: Decodable {
  let access_token: String
  let token_type: String
  let expires_in: Int?
  let refresh_token: String?
  let scope: String?
}

/// Talks to the token and revocation endpoints as a public client (`token_endpoint_auth_method=none`).
/// rust-idp binds a public client's tokens to a DPoP key, so every token request carries a proof;
/// revocation takes none.
public struct TokenClient: Sendable {
  public let discovery: Discovery
  public let clientID: String
  public let transport: any HTTPTransport

  public init(discovery: Discovery, clientID: String, transport: any HTTPTransport) {
    self.discovery = discovery
    self.clientID = clientID
    self.transport = transport
  }

  public func exchange(
    code: String, for request: AuthorizationRequest, key: DPoPKey, now: Date = .now
  ) async throws -> Tokens {
    try await post(
      [
        ("grant_type", "authorization_code"),
        ("code", code),
        ("redirect_uri", request.redirectURI.absoluteString),
        ("client_id", clientID),
        ("code_verifier", request.verifier),
      ], requestedScope: request.scope, previousRefreshToken: nil, key: key, now: now)
  }

  public func refresh(_ tokens: Tokens, now: Date = .now) async throws -> Tokens {
    guard let refreshToken = tokens.refreshToken else { throw AmateError.badStatus(401, nil) }
    return try await post(
      [
        ("grant_type", "refresh_token"),
        ("refresh_token", refreshToken),
        ("client_id", clientID),
      ], requestedScope: tokens.scope.sorted().joined(separator: " "),
      previousRefreshToken: refreshToken, key: tokens.key, now: now)
  }

  /// Revokes the refresh token and the access token (RFC 7009), so signing out also ends them on
  /// the server. Tries both even if the first fails, then throws the first failure. Does nothing
  /// when the server lists no revocation endpoint.
  public func revoke(_ tokens: Tokens) async throws {
    guard let endpoint = discovery.revocationEndpoint else { return }
    let pairs = [(tokens.refreshToken, "refresh_token"), (tokens.accessToken, "access_token")]
    var failure: (any Error)?
    for case let (token?, hint) in pairs {
      var request = URLRequest(url: endpoint)
      request.httpMethod = "POST"
      request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
      request.httpBody = formBody([("token", token), ("token_type_hint", hint), ("client_id", clientID)])
      do {
        let (data, response) = try await transport.send(request)
        try checkStatus(data, response)
      } catch {
        failure = failure ?? error
      }
    }
    if let failure { throw failure }
  }

  private func post(
    _ fields: [(String, String)], requestedScope: String, previousRefreshToken: String?,
    key: DPoPKey, now: Date
  ) async throws -> Tokens {
    var request = URLRequest(url: discovery.tokenEndpoint)
    request.httpMethod = "POST"
    request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue(
      try key.proof(method: "POST", url: discovery.tokenEndpoint, now: now),
      forHTTPHeaderField: "DPoP")
    request.httpBody = formBody(fields)
    let (data, response) = try await transport.send(request)
    try checkStatus(data, response)
    let body: TokenResponse
    do {
      body = try JSONDecoder().decode(TokenResponse.self, from: data)
    } catch {
      throw AmateError.invalidResponse
    }
    // A Bearer token here would mean the server did not bind it to the key.
    guard body.token_type.lowercased() == "dpop" else {
      throw AmateError.unsupportedTokenType(body.token_type)
    }
    // RFC 6749 section 5.1: an omitted scope means the requested scope was granted.
    let scope = Set((body.scope ?? requestedScope).split(separator: " ").map(String.init))
    let tokens = Tokens(
      accessToken: body.access_token,
      refreshToken: body.refresh_token ?? previousRefreshToken,
      expiresAt: now.addingTimeInterval(TimeInterval(body.expires_in ?? 0)),
      scope: scope,
      key: key)
    // Refresh cannot add ciba:approve later, so a token without it means signing in again.
    guard tokens.canApprove else { throw AmateError.missingApprovalScope }
    return tokens
  }
}
