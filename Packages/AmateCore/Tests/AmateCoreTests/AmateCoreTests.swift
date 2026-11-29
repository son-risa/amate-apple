import Foundation
import Testing

@testable import AmateCore

final class StubTransport: HTTPTransport, @unchecked Sendable {
  private let lock = NSLock()
  private var responses: [(Int, String)]
  private(set) var requests: [URLRequest] = []

  init(_ responses: [(Int, String)]) { self.responses = responses }

  func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    let (status, body) = lock.withLock {
      requests.append(request)
      return responses.removeFirst()
    }
    let response = HTTPURLResponse(
      url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
    return (Data(body.utf8), response)
  }
}

let issuer = URL(string: "https://id.example/oidc")!
let redirect = URL(string: "https://app.example/oauth/ios/callback")!
let discoveryJSON = """
  {"issuer":"https://id.example/oidc","authorization_endpoint":"https://id.example/oidc/authorize",
  "token_endpoint":"https://id.example/oidc/token",
  "custom_endpoints":{"ciba_pending":"https://id.example/oidc/ciba/pending"}}
  """

func discovery() async throws -> Discovery {
  try await Discovery.fetch(issuer: issuer, transport: StubTransport([(200, discoveryJSON)]))
}

func request(state: String = "S", verifier: String = "V") async throws -> AuthorizationRequest {
  var values = [state, verifier]
  return try AuthorizationRequest.make(
    discovery: try await discovery(), clientID: "c1", redirectURI: redirect,
    scope: "openid offline_access ciba:approve", random: { values.removeFirst() })
}

func form(_ request: URLRequest) -> [String: String] {
  let body = String(decoding: request.httpBody ?? Data(), as: UTF8.self)
  var out: [String: String] = [:]
  for pair in body.split(separator: "&") {
    let parts = pair.split(separator: "=", maxSplits: 1).map {
      String($0).removingPercentEncoding ?? String($0)
    }
    out[parts[0]] = parts.count > 1 ? parts[1] : ""
  }
  return out
}

@Suite struct DiscoveryTests {
  @Test func readsEndpoints() async throws {
    let transport = StubTransport([(200, discoveryJSON)])
    let d = try await Discovery.fetch(issuer: issuer, transport: transport)
    #expect(transport.requests[0].url?.absoluteString == "https://id.example/oidc/.well-known/openid-configuration")
    #expect(d.tokenEndpoint.absoluteString == "https://id.example/oidc/token")
    #expect(d.customEndpoints["ciba_pending"]?.absoluteString == "https://id.example/oidc/ciba/pending")
  }

  @Test func customEndpointsMayBeAbsent() async throws {
    let json = discoveryJSON.replacingOccurrences(
      of: ",\n\"custom_endpoints\":{\"ciba_pending\":\"https://id.example/oidc/ciba/pending\"}", with: "")
    let d = try await Discovery.fetch(issuer: issuer, transport: StubTransport([(200, json)]))
    #expect(d.customEndpoints.isEmpty)
  }

  @Test func rejectsAnotherIssuer() async {
    let json = discoveryJSON.replacingOccurrences(
      of: "\"issuer\":\"https://id.example/oidc\"", with: "\"issuer\":\"https://evil.example/oidc\"")
    await #expect(throws: AmateError.invalidDiscovery) {
      try await Discovery.fetch(issuer: issuer, transport: StubTransport([(200, json)]))
    }
  }

  @Test func rejectsPlainHTTPEndpoint() async {
    let json = discoveryJSON.replacingOccurrences(
      of: "https://id.example/oidc/token", with: "http://id.example/oidc/token")
    await #expect(throws: AmateError.invalidDiscovery) {
      try await Discovery.fetch(issuer: issuer, transport: StubTransport([(200, json)]))
    }
  }

  @Test func reportsStatus() async {
    await #expect(throws: AmateError.badStatus(503, nil)) {
      try await Discovery.fetch(issuer: issuer, transport: StubTransport([(503, "")]))
    }
  }
}

@Suite struct AuthorizationTests {
  @Test func challengeMatchesRFC7636() {
    #expect(
      PKCE.challenge(for: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
        == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
  }

  @Test func randomTokensDiffer() throws {
    let a = try PKCE.randomToken()
    #expect(a.count == 43)
    #expect(a != (try PKCE.randomToken()))
  }

  @Test func buildsURL() async throws {
    let r = try await request()
    let items = URLComponents(url: r.url, resolvingAgainstBaseURL: false)!.queryItems!
    let query = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    #expect(r.url.absoluteString.hasPrefix("https://id.example/oidc/authorize?"))
    #expect(query["response_type"] == "code")
    #expect(query["client_id"] == "c1")
    #expect(query["redirect_uri"] == redirect.absoluteString)
    #expect(query["scope"] == "openid offline_access ciba:approve")
    #expect(query["state"] == "S")
    #expect(query["code_challenge"] == PKCE.challenge(for: "V"))
    #expect(query["code_challenge_method"] == "S256")
  }

  @Test func acceptsMatchingCallback() async throws {
    let r = try await request()
    let url = URL(string: "https://app.example/oauth/ios/callback?code=abc&state=S&iss=https%3A%2F%2Fid.example%2Foidc")!
    #expect(try r.code(from: url) == "abc")
  }

  @Test(arguments: [
    "http://app.example/oauth/ios/callback?code=abc&state=S",
    "https://evil.example/oauth/ios/callback?code=abc&state=S",
    "https://app.example:8443/oauth/ios/callback?code=abc&state=S",
    "https://app.example/oauth/ios/callback/x?code=abc&state=S",
    "https://app.example/oauth/ios/callback?code=abc&state=T",
    "https://app.example/oauth/ios/callback?code=abc",
    "https://app.example/oauth/ios/callback?code=abc&state=S&state=S",
    "https://app.example/oauth/ios/callback?code=abc&code=def&state=S",
    "https://app.example/oauth/ios/callback?code=&state=S",
    "https://app.example/oauth/ios/callback?state=S",
    "https://app.example/oauth/ios/callback?code=abc&state=S&iss=https%3A%2F%2Fevil.example",
  ])
  func rejectsCallback(_ callback: String) async throws {
    let r = try await request()
    #expect(throws: AmateError.invalidCallback) { try r.code(from: URL(string: callback)!) }
  }

  @Test func reportsDenial() async throws {
    let r = try await request()
    let url = URL(string: "https://app.example/oauth/ios/callback?error=access_denied&state=S")!
    #expect(throws: AmateError.authorizationDenied("access_denied")) { try r.code(from: url) }
  }

  @Test func denialWithWrongStateIsInvalid() async throws {
    let r = try await request()
    let url = URL(string: "https://app.example/oauth/ios/callback?error=access_denied&state=T")!
    #expect(throws: AmateError.invalidCallback) { try r.code(from: url) }
  }
}

@Suite struct TokenTests {
  let now = Date(timeIntervalSince1970: 1_000_000)

  @Test func exchangesCode() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at","token_type":"Bearer","expires_in":300,"refresh_token":"rt","scope":"openid offline_access ciba:approve"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let tokens = try await client.exchange(code: "abc", for: try await request(), now: now)
    #expect(tokens == Tokens(
      accessToken: "at", refreshToken: "rt", expiresAt: now.addingTimeInterval(300),
      scope: ["openid", "offline_access", "ciba:approve"]))
    let sent = transport.requests[0]
    #expect(sent.url?.absoluteString == "https://id.example/oidc/token")
    #expect(sent.httpMethod == "POST")
    #expect(sent.value(forHTTPHeaderField: "Authorization") == nil)
    #expect(form(sent) == [
      "grant_type": "authorization_code", "code": "abc", "redirect_uri": redirect.absoluteString,
      "client_id": "c1", "code_verifier": "V",
    ])
  }

  @Test func omittedScopeMeansRequested() async throws {
    let transport = StubTransport([(200, #"{"access_token":"at","token_type":"bearer","expires_in":60}"#)])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let tokens = try await client.exchange(code: "abc", for: try await request(), now: now)
    #expect(tokens.canApprove)
    #expect(tokens.refreshToken == nil)
  }

  @Test func refusesTokenWithoutApprovalScope() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at","token_type":"Bearer","expires_in":60,"scope":"openid"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let r = try await request()
    await #expect(throws: AmateError.missingApprovalScope) {
      try await client.exchange(code: "abc", for: r, now: now)
    }
  }

  @Test func refusesDPoPToken() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at","token_type":"DPoP","expires_in":60,"scope":"ciba:approve"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let r = try await request()
    await #expect(throws: AmateError.unsupportedTokenType("DPoP")) {
      try await client.exchange(code: "abc", for: r, now: now)
    }
  }

  @Test func reportsOAuthError() async throws {
    let transport = StubTransport([(400, #"{"error":"invalid_grant"}"#)])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let r = try await request()
    await #expect(throws: AmateError.badStatus(400, "invalid_grant")) {
      try await client.exchange(code: "abc", for: r, now: now)
    }
  }

  @Test func refreshKeepsOldRefreshTokenWhenNotRotated() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at2","token_type":"Bearer","expires_in":60,"scope":"ciba:approve openid"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let old = Tokens(accessToken: "at", refreshToken: "rt", expiresAt: now, scope: ["ciba:approve", "openid"])
    let tokens = try await client.refresh(old, now: now)
    #expect(tokens.accessToken == "at2")
    #expect(tokens.refreshToken == "rt")
    #expect(form(transport.requests[0]) == ["grant_type": "refresh_token", "refresh_token": "rt", "client_id": "c1"])
  }
}
