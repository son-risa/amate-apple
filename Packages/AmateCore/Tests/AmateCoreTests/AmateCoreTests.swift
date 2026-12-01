import CryptoKit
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

  @Test func rejectsPlainHTTPRevocationEndpoint() async {
    let json = discoveryJSON.replacingOccurrences(
      of: #""token_endpoint""#, with: #""revocation_endpoint":"http://id.example/oidc/revoke","token_endpoint""#)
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
  let key = DPoPKey()

  @Test func exchangesCode() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at","token_type":"DPoP","expires_in":300,"refresh_token":"rt","scope":"openid offline_access ciba:approve"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let tokens = try await client.exchange(code: "abc", for: try await request(), key: key, now: now)
    #expect(tokens == Tokens(
      accessToken: "at", refreshToken: "rt", expiresAt: now.addingTimeInterval(300),
      scope: ["openid", "offline_access", "ciba:approve"], key: key))
    let sent = transport.requests[0]
    #expect(sent.url?.absoluteString == "https://id.example/oidc/token")
    #expect(sent.httpMethod == "POST")
    #expect(sent.value(forHTTPHeaderField: "Authorization") == nil)
    let proof = try Proof(sent.value(forHTTPHeaderField: "DPoP"))
    #expect(proof.payload["htm"] as? String == "POST")
    #expect(proof.payload["htu"] as? String == "https://id.example/oidc/token")
    #expect(proof.payload["iat"] as? Int == 1_000_000)
    #expect(proof.payload["ath"] == nil)
    #expect(proof.publicKey == key.publicKeyForTests)
    #expect(form(sent) == [
      "grant_type": "authorization_code", "code": "abc", "redirect_uri": redirect.absoluteString,
      "client_id": "c1", "code_verifier": "V",
    ])
  }

  @Test func omittedScopeMeansRequested() async throws {
    let transport = StubTransport([(200, #"{"access_token":"at","token_type":"dpop","expires_in":60}"#)])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let tokens = try await client.exchange(code: "abc", for: try await request(), key: key, now: now)
    #expect(tokens.canApprove)
    #expect(tokens.refreshToken == nil)
  }

  @Test func refusesTokenWithoutApprovalScope() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at","token_type":"DPoP","expires_in":60,"scope":"openid"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let r = try await request()
    await #expect(throws: AmateError.missingApprovalScope) {
      try await client.exchange(code: "abc", for: r, key: key, now: now)
    }
  }

  @Test func refusesBearerToken() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at","token_type":"Bearer","expires_in":60,"scope":"ciba:approve"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let r = try await request()
    await #expect(throws: AmateError.unsupportedTokenType("Bearer")) {
      try await client.exchange(code: "abc", for: r, key: key, now: now)
    }
  }

  @Test func reportsOAuthError() async throws {
    let transport = StubTransport([(400, #"{"error":"invalid_grant"}"#)])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let r = try await request()
    await #expect(throws: AmateError.badStatus(400, "invalid_grant")) {
      try await client.exchange(code: "abc", for: r, key: key, now: now)
    }
  }

  func revocable() async throws -> Discovery {
    let json = discoveryJSON.replacingOccurrences(
      of: #""token_endpoint""#, with: #""revocation_endpoint":"https://id.example/oidc/revoke","token_endpoint""#)
    return try await Discovery.fetch(issuer: issuer, transport: StubTransport([(200, json)]))
  }

  @Test func revokesRefreshAndAccessTokens() async throws {
    let transport = StubTransport([(200, ""), (200, "")])
    let client = TokenClient(discovery: try await revocable(), clientID: "c1", transport: transport)
    let tokens = Tokens(accessToken: "at", refreshToken: "rt", expiresAt: now, scope: ["ciba:approve"], key: key)
    try await client.revoke(tokens)
    try #require(transport.requests.count == 2)
    #expect(transport.requests.map { $0.url?.absoluteString } == Array(repeating: "https://id.example/oidc/revoke", count: 2))
    #expect(transport.requests.map { $0.httpMethod } == ["POST", "POST"])
    #expect(form(transport.requests[0]) == ["token": "rt", "token_type_hint": "refresh_token", "client_id": "c1"])
    #expect(form(transport.requests[1]) == ["token": "at", "token_type_hint": "access_token", "client_id": "c1"])
  }

  @Test func revokeTriesBothAndReportsServerFailure() async throws {
    let transport = StubTransport([(503, ""), (200, "")])
    let client = TokenClient(discovery: try await revocable(), clientID: "c1", transport: transport)
    let tokens = Tokens(accessToken: "at", refreshToken: "rt", expiresAt: now, scope: ["ciba:approve"], key: key)
    await #expect(throws: AmateError.self) { try await client.revoke(tokens) }
    try #require(transport.requests.count == 2)
    #expect(form(transport.requests[1])["token"] == "at")
  }

  @Test func revokeWithoutEndpointSendsNothing() async throws {
    let transport = StubTransport([(200, "")])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let tokens = Tokens(accessToken: "at", refreshToken: nil, expiresAt: now, scope: ["ciba:approve"], key: key)
    try await client.revoke(tokens)
    #expect(transport.requests.isEmpty)
  }

  @Test func refreshKeepsOldRefreshTokenWhenNotRotated() async throws {
    let transport = StubTransport([
      (200, #"{"access_token":"at2","token_type":"DPoP","expires_in":60,"scope":"ciba:approve openid"}"#)
    ])
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    let old = Tokens(
      accessToken: "at", refreshToken: "rt", expiresAt: now, scope: ["ciba:approve", "openid"],
      key: key)
    let tokens = try await client.refresh(old, now: now)
    #expect(tokens.accessToken == "at2")
    #expect(tokens.refreshToken == "rt")
    #expect(tokens.key == key)
    #expect(try Proof(transport.requests[0].value(forHTTPHeaderField: "DPoP")).publicKey == key.publicKeyForTests)
    #expect(form(transport.requests[0]) == ["grant_type": "refresh_token", "refresh_token": "rt", "client_id": "c1"])
  }
}

extension DPoPKey {
  var publicKeyForTests: Data {
    let json = try! JSONEncoder().encode(self)
    let raw = try! JSONDecoder().decode(Data.self, from: json)
    return try! P256.Signing.PrivateKey(rawRepresentation: raw).publicKey.x963Representation
  }
}

func base64URLDecode(_ s: Substring) throws -> Data {
  var b = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
  b += String(repeating: "=", count: (4 - b.count % 4) % 4)
  guard let data = Data(base64Encoded: b) else { throw AmateError.invalidResponse }
  return data
}

/// A DPoP proof checked the way rust-idp checks it: header fields, then the signature with the embedded key.
struct Proof {
  let header: [String: Any]
  let payload: [String: Any]
  let publicKey: Data

  init(_ compact: String?) throws {
    let parts = try #require(compact).split(separator: ".", omittingEmptySubsequences: false)
    try #require(parts.count == 3)
    header = try #require(JSONSerialization.jsonObject(with: base64URLDecode(parts[0])) as? [String: Any])
    payload = try #require(JSONSerialization.jsonObject(with: base64URLDecode(parts[1])) as? [String: Any])
    #expect(header["typ"] as? String == "dpop+jwt")
    #expect(header["alg"] as? String == "ES256")
    let jwk = try #require(header["jwk"] as? [String: String])
    #expect(jwk["kty"] == "EC" && jwk["crv"] == "P-256" && jwk["d"] == nil)
    let x = try base64URLDecode(Substring(try #require(jwk["x"])))
    let y = try base64URLDecode(Substring(try #require(jwk["y"])))
    let key = try P256.Signing.PublicKey(x963Representation: Data([4]) + x + y)
    let signature = try P256.Signing.ECDSASignature(rawRepresentation: base64URLDecode(parts[2]))
    #expect(key.isValidSignature(signature, for: Data("\(parts[0]).\(parts[1])".utf8)))
    publicKey = key.x963Representation
  }
}

@Suite struct DPoPTests {
  let now = Date(timeIntervalSince1970: 1_000_000)

  @Test func proofDropsQueryAndFragmentFromHTU() throws {
    let proof = try Proof(
      DPoPKey().proof(method: "GET", url: URL(string: "https://id.example/oidc/ciba/pending?x=1#f")!, now: now))
    #expect(proof.payload["htm"] as? String == "GET")
    #expect(proof.payload["htu"] as? String == "https://id.example/oidc/ciba/pending")
  }

  @Test func eachProofHasItsOwnJTI() throws {
    let key = DPoPKey()
    let url = URL(string: "https://id.example/oidc/token")!
    let a = try Proof(key.proof(method: "POST", url: url, now: now)).payload["jti"] as? String
    let b = try Proof(key.proof(method: "POST", url: url, now: now)).payload["jti"] as? String
    #expect(a != nil && a != b)
  }

  @Test func keySurvivesEncoding() throws {
    let key = DPoPKey()
    let tokens = Tokens(accessToken: "at", refreshToken: "rt", expiresAt: now, scope: ["ciba:approve"], key: key)
    let decoded = try JSONDecoder().decode(Tokens.self, from: JSONEncoder().encode(tokens))
    #expect(decoded == tokens)
    #expect(decoded.key != DPoPKey())
  }
}

@Suite struct ApprovalTests {
  let now = Date(timeIntervalSince1970: 1_000_000)
  let tokens = Tokens(
    accessToken: "at", refreshToken: "rt", expiresAt: Date(timeIntervalSince1970: 2_000_000),
    scope: ["ciba:approve"], key: DPoPKey())

  func client(_ responses: [(Int, String)]) async throws -> (ApprovalClient, StubTransport) {
    let transport = StubTransport(responses)
    return (ApprovalClient(discovery: try await discovery(), transport: transport), transport)
  }

  /// The checks rust-idp's `authenticate_token` makes on a DPoP-bound access token.
  func expectBound(_ request: URLRequest, _ method: String, _ url: String) throws {
    #expect(request.httpMethod == method)
    #expect(request.url?.absoluteString == url)
    #expect(request.value(forHTTPHeaderField: "Authorization") == "DPoP at")
    let proof = try Proof(request.value(forHTTPHeaderField: "DPoP"))
    #expect(proof.payload["htm"] as? String == method)
    #expect(proof.payload["htu"] as? String == url)
    #expect(proof.payload["ath"] as? String == Data(SHA256.hash(data: Data("at".utf8))).base64URL)
    #expect(proof.publicKey == tokens.key.publicKeyForTests)
  }

  @Test func listsPending() async throws {
    let (client, transport) = try await client([
      (200, #"[{"auth_req_id":"r-1_a","client_id":"rp","scope":"openid","binding_message":"Sign in to X","authorization_details":null}]"#)
    ])
    let items = try await client.pending(tokens, now: now)
    #expect(items == [PendingApproval(id: "r-1_a", clientID: "rp", scope: "openid", bindingMessage: "Sign in to X")])
    try expectBound(transport.requests[0], "GET", "https://id.example/oidc/ciba/pending")
  }

  @Test func readsTimeLeft() async throws {
    let (client, _) = try await client([
      (200, #"[{"auth_req_id":"r1","client_id":"rp","scope":"openid","binding_message":"","expires_in":287}]"#)
    ])
    let item = try #require(try await client.pending(tokens, now: now).first)
    #expect(item.expiresIn == 287)
    #expect(item.deadline(receivedAt: now) == now.addingTimeInterval(287))
  }

  @Test func listsWithoutTimeLeftFromOlderServers() async throws {
    let (client, _) = try await client([
      (200, #"[{"auth_req_id":"r1","client_id":"rp","scope":"openid","binding_message":""}]"#)
    ])
    let item = try #require(try await client.pending(tokens, now: now).first)
    #expect(item.deadline(receivedAt: now) == nil)
  }

  @Test(arguments: ["a/b", "a.b", "", "__x", "a%2Fb"])
  func refusesMalformedID(_ id: String) async throws {
    let (client, _) = try await client([
      (200, #"[{"auth_req_id":"\#(id)","client_id":"rp","scope":"","binding_message":""}]"#)
    ])
    await #expect(throws: AmateError.invalidResponse) { try await client.pending(tokens, now: now) }
    await #expect(throws: AmateError.invalidResponse) { try await client.reject(id, tokens, now: now) }
  }

  @Test func readsPasskeyOptions() async throws {
    let (client, transport) = try await client([
      (200, #"{"challenge":"AQID","rpId":"id.example","timeout":60000,"userVerification":"required","allowCredentials":[{"type":"public-key","id":"_-8","transports":["internal"]}]}"#)
    ])
    let options = try await client.passkeyOptions(for: "r1", tokens, now: now)
    #expect(options == AssertionOptions(
      challenge: Data([1, 2, 3]), relyingParty: "id.example", allowedCredentials: [Data([0xff, 0xef])]))
    try expectBound(transport.requests[0], "POST", "https://id.example/oidc/ciba/r1/passkey-options")
  }

  @Test func refusesOptionsForAnotherRelyingParty() async throws {
    let (client, _) = try await client([
      (200, #"{"challenge":"AQID","rpId":"evil.example","allowCredentials":[]}"#)
    ])
    await #expect(throws: AmateError.invalidResponse) { try await client.passkeyOptions(for: "r1", tokens, now: now) }
  }

  @Test func noPasskey() async throws {
    let (client, _) = try await client([(400, "no passkey")])
    await #expect(throws: AmateError.noPasskey) { try await client.passkeyOptions(for: "r1", tokens, now: now) }
  }

  @Test func approvesWithAssertionOnly() async throws {
    let (client, transport) = try await client([(200, #"{"ok":true}"#)])
    try await client.approve("r1", with: PasskeyAssertion(
      credentialID: Data([0xff, 0xef]), clientDataJSON: Data("{}".utf8), authenticatorData: Data([1]),
      signature: Data([2]), userID: nil))
    let sent = transport.requests[0]
    #expect(sent.httpMethod == "POST")
    #expect(sent.url?.absoluteString == "https://id.example/oidc/ciba/r1/approve")
    #expect(sent.value(forHTTPHeaderField: "Authorization") == nil)
    #expect(sent.value(forHTTPHeaderField: "DPoP") == nil)
    let body = try #require(JSONSerialization.jsonObject(with: sent.httpBody ?? Data()) as? [String: Any])
    #expect(body["id"] as? String == "_-8")
    #expect(body["response"] as? [String: String] == [
      "clientDataJSON": "e30", "authenticatorData": "AQ", "signature": "Ag",
    ])
  }

  @Test(arguments: [400, 401])
  func refusedPasskey(_ status: Int) async throws {
    let (client, _) = try await client([(status, "passkey verify failed: x")])
    await #expect(throws: AmateError.passkeyRejected) {
      try await client.approve("r1", with: PasskeyAssertion(
        credentialID: Data([1]), clientDataJSON: Data(), authenticatorData: Data(), signature: Data(), userID: nil))
    }
  }

  @Test func alreadyHandled() async throws {
    let (client, _) = try await client([(409, "already handled")])
    await #expect(throws: AmateError.badStatus(409, nil)) { try await client.reject("r1", tokens, now: now) }
  }

  @Test func rejects() async throws {
    let (client, transport) = try await client([(204, "")])
    try await client.reject("r1", tokens, now: now)
    try expectBound(transport.requests[0], "POST", "https://id.example/oidc/ciba/r1/reject")
  }
}

@Suite struct TokenSessionTests {
  let now = Date(timeIntervalSince1970: 1_000_000)
  let refreshed = #"{"access_token":"at2","token_type":"DPoP","expires_in":300,"refresh_token":"rt2","scope":"openid ciba:approve"}"#

  func session(expiresIn: TimeInterval, _ transport: StubTransport, saved: Saved) async throws -> TokenSession {
    let tokens = Tokens(
      accessToken: "at", refreshToken: "rt", expiresAt: now.addingTimeInterval(expiresIn),
      scope: ["openid", "ciba:approve"], key: DPoPKey())
    let client = TokenClient(discovery: try await discovery(), clientID: "c1", transport: transport)
    return TokenSession(tokens: tokens, client: client, save: { saved.append($0) })
  }

  @Test func freshTokensAreReturnedAsIs() async throws {
    let transport = StubTransport([])
    let saved = Saved()
    let tokens = try await session(expiresIn: 300, transport, saved: saved).current(now: now)
    #expect(tokens.accessToken == "at")
    #expect(transport.requests.isEmpty && saved.all.isEmpty)
  }

  @Test func expiringTokensAreRefreshedAndSaved() async throws {
    let transport = StubTransport([(200, refreshed)])
    let saved = Saved()
    let session = try await session(expiresIn: 10, transport, saved: saved)
    let tokens = try await session.current(now: now)
    #expect(tokens.accessToken == "at2" && tokens.refreshToken == "rt2")
    #expect(saved.all == [tokens])
    #expect(form(transport.requests[0])["refresh_token"] == "rt")
    #expect(try await session.current(now: now) == tokens)
    #expect(transport.requests.count == 1)
  }

  @Test func concurrentCallersShareOneRefresh() async throws {
    let transport = StubTransport([(200, refreshed), (400, #"{"error":"invalid_grant"}"#)])
    let session = try await session(expiresIn: 10, transport, saved: Saved())
    async let a = session.current(now: now)
    async let b = session.current(now: now)
    let (x, y) = try await (a, b)
    #expect(x.accessToken == "at2" && y.accessToken == "at2")
    #expect(transport.requests.count == 1)
  }
}

final class Saved: @unchecked Sendable {
  private let lock = NSLock()
  private var items: [Tokens] = []
  var all: [Tokens] { lock.withLock { items } }
  func append(_ tokens: Tokens) { lock.withLock { items.append(tokens) } }
}
