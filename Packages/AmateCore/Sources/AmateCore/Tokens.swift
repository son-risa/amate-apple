import Foundation

public let approvalScope = "ciba:approve"

public struct Tokens: Codable, Sendable, Equatable {
  public let accessToken: String
  public let refreshToken: String?
  public let expiresAt: Date
  public let scope: Set<String>

  public var canApprove: Bool { scope.contains(approvalScope) }
}

private struct TokenResponse: Decodable {
  let access_token: String
  let token_type: String
  let expires_in: Int?
  let refresh_token: String?
  let scope: String?
}

/// Talks to the token endpoint as a public client (`token_endpoint_auth_method=none`).
public struct TokenClient: Sendable {
  public let discovery: Discovery
  public let clientID: String
  public let transport: any HTTPTransport

  public init(discovery: Discovery, clientID: String, transport: any HTTPTransport) {
    self.discovery = discovery
    self.clientID = clientID
    self.transport = transport
  }

  public func exchange(code: String, for request: AuthorizationRequest, now: Date = .now)
    async throws -> Tokens
  {
    try await post(
      [
        ("grant_type", "authorization_code"),
        ("code", code),
        ("redirect_uri", request.redirectURI.absoluteString),
        ("client_id", clientID),
        ("code_verifier", request.verifier),
      ], requestedScope: request.scope, previousRefreshToken: nil, now: now)
  }

  public func refresh(_ tokens: Tokens, now: Date = .now) async throws -> Tokens {
    guard let refreshToken = tokens.refreshToken else { throw AmateError.badStatus(401, nil) }
    return try await post(
      [
        ("grant_type", "refresh_token"),
        ("refresh_token", refreshToken),
        ("client_id", clientID),
      ], requestedScope: tokens.scope.sorted().joined(separator: " "),
      previousRefreshToken: refreshToken, now: now)
  }

  private func post(
    _ fields: [(String, String)], requestedScope: String, previousRefreshToken: String?, now: Date
  ) async throws -> Tokens {
    var request = URLRequest(url: discovery.tokenEndpoint)
    request.httpMethod = "POST"
    request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.httpBody = formBody(fields)
    let (data, response) = try await transport.send(request)
    try checkStatus(data, response)
    let body: TokenResponse
    do {
      body = try JSONDecoder().decode(TokenResponse.self, from: data)
    } catch {
      throw AmateError.invalidResponse
    }
    // DPoP-bound tokens need a proof on every call, which this client does not send yet.
    guard body.token_type.lowercased() == "bearer" else {
      throw AmateError.unsupportedTokenType(body.token_type)
    }
    // RFC 6749 section 5.1: an omitted scope means the requested scope was granted.
    let scope = Set((body.scope ?? requestedScope).split(separator: " ").map(String.init))
    let tokens = Tokens(
      accessToken: body.access_token,
      refreshToken: body.refresh_token ?? previousRefreshToken,
      expiresAt: now.addingTimeInterval(TimeInterval(body.expires_in ?? 0)),
      scope: scope)
    // Refresh cannot add ciba:approve later, so a token without it means signing in again.
    guard tokens.canApprove else { throw AmateError.missingApprovalScope }
    return tokens
  }
}
