import Security
import XCTest
import os

@testable import Amate

private struct Empty: Decodable {}

/// Where the portal session is kept (RD-66).
@MainActor
final class SessionStorageTests: XCTestCase {
  private func keychainItem(_ account: String) -> [String: Any]? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "org.qm.portal-session",
      kSecAttrAccount as String: account,
      kSecReturnAttributes as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var result: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
    return result as? [String: Any]
  }

  #if os(iOS)
  func testSessionIsAKeychainItemOnlyThisUnlockedDeviceCanRead() throws {
    let client = APIClient(baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!)
    defer { client.signOut() }
    try client.saveSession("keychain-session")
    let item = try XCTUnwrap(keychainItem(client.baseURL.absoluteString))
    XCTAssertEqual(
      item[kSecAttrAccessible as String] as? String,
      kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
  }
  #endif

  func testEachWorkspaceAddressHasItsOwnItem() throws {
    let first = APIClient(baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!)
    let second = APIClient(baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!)
    defer {
      first.signOut()
      second.signOut()
    }
    try first.saveSession("first-session")
    XCTAssertNil(second.vault.read())
    try second.saveSession("second-session")
    XCTAssertEqual(first.vault.read(), "first-session")
    XCTAssertEqual(second.vault.read(), "second-session")
  }

  func testSessionIsNotWrittenToUserDefaults() throws {
    let token = "defaults-probe-\(UUID().uuidString)"
    let client = APIClient(baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!)
    defer { client.signOut() }
    try client.saveSession(token)
    let stored = UserDefaults.standard.dictionaryRepresentation().values.map { "\($0)" }
    XCTAssertFalse(stored.contains { $0.contains(token) })
  }
}

/// A 401 from any request signs the app out, except redeeming the sign-in code (RD-67).
@MainActor
final class UnauthorizedTests: XCTestCase {
  func testUnauthorizedAnswerDropsTheSessionAndTheKeychainItem() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /api/sessions", status: 401, "{}")
    let client = server.client()
    try client.saveSession("expiring-session")
    do {
      let _: Empty = try await client.fetch("api/sessions")
      XCTFail("A 401 answer must not succeed")
    } catch QMError.signedOut {}
    XCTAssertFalse(client.hasSession)
    XCTAssertNil(client.vault.read())
  }

  #if os(iOS)
  func testUnauthorizedAnswerReturnsTheModelToSignedOut() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /me", status: 401, "{}")
    let model = AppModel(
      defaults: UserDefaults(suiteName: "unauthorized-\(server.host)")!,
      configuredURL: "https://\(server.host)", configuration: server.configuration)
    let client = try XCTUnwrap(model.client)
    try client.saveSession("expiring-session")
    defer { model.signOut() }
    model.identity = Identity(user: "alice", companyName: nil, displayName: nil)
    model.conversations = [
      try JSONDecoder().decode(
        Conversation.self,
        from: Data(
          #"{"id":"a","scopeId":"personal:alice","threadRef":"web:alice:a","surface":"web","canContinue":true}"#
            .utf8))
    ]
    await model.load()
    XCTAssertFalse(client.hasSession)
    XCTAssertNil(client.vault.read())
    XCTAssertNil(model.identity)
    XCTAssertTrue(model.conversations.isEmpty)
  }
  #endif

  func testFailedCodeRedemptionKeepsTheCurrentSession() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /auth/desktop/redeem", status: 401, "{}")
    let client = server.client()
    try client.saveSession("existing-session")
    defer { client.signOut() }
    do {
      _ = try await client.redeemSignIn(code: "code", verifier: "verifier", state: "state")
      XCTFail("A 401 redemption must not succeed")
    } catch {}
    XCTAssertTrue(client.hasSession)
    XCTAssertEqual(client.vault.read(), "existing-session")
  }
}

/// The session travels only as the portal_session cookie to the workspace, and is renewed only
/// from AMATE's portal_session cookie (RD-70).
@MainActor
final class SessionCookieTests: XCTestCase {
  func testRequestsCarryOnlyThePortalSessionCookie() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /api/sessions", "{}")
    let client = server.client()
    try client.saveSession("cookie-session")
    defer { client.signOut() }
    let _: Empty = try await client.fetch("api/sessions")
    let call = try XCTUnwrap(server.calls(to: "GET /api/sessions").first)
    XCTAssertEqual(call.headers["Cookie"], "portal_session=cookie-session")
    XCTAssertEqual(call.url.host, server.host)
  }

  func testTheClientKeepsNoCookieStoreAndNoResponseCache() throws {
    let client = APIClient(
      baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!,
      configuration: .ephemeral)
    let session = try XCTUnwrap(
      Mirror(reflecting: client).children.first { $0.label == "session" || $0.label == "_session" }?
        .value as? URLSession)
    XCTAssertNil(session.configuration.httpCookieStorage)
    XCTAssertNil(session.configuration.urlCache)
    XCTAssertFalse(session.configuration.httpShouldSetCookies)
  }

  func testAPathCannotPointRequestsAtAnotherHost() {
    let client = APIClient(baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!)
    for path in ["//other.example/api/sessions", "https://other.example/api", "@other.example/x"] {
      XCTAssertEqual(client.url(path).host, client.baseURL.host, path)
    }
  }

  func testOtherCookiesAreNeitherKeptNorSentBack() async throws {
    let server = NativeRouteProtocol.Server()
    server.state.withLock {
      $0.replies["GET /api/sessions"] = [
        .init(
          body: "{}",
          headers: ["Set-Cookie": "tracker=1; Path=/, portal_session=renewed-session; Path=/; HttpOnly"]),
        .init(body: "{}"),
      ]
    }
    let client = server.client()
    try client.saveSession("first-session")
    defer { client.signOut() }
    let _: Empty = try await client.fetch("api/sessions")
    let _: Empty = try await client.fetch("api/sessions")
    let calls = server.calls(to: "GET /api/sessions")
    XCTAssertEqual(calls.count, 2)
    XCTAssertEqual(calls[1].headers["Cookie"], "portal_session=renewed-session")
    XCTAssertEqual(client.vault.read(), "renewed-session")
  }

  func testACookieWithAnotherNameDoesNotReplaceTheSession() async throws {
    let server = NativeRouteProtocol.Server()
    server.state.withLock {
      $0.replies["GET /api/sessions"] = [
        .init(body: "{}", headers: ["Set-Cookie": "session=other-session; Path=/; HttpOnly"])
      ]
    }
    let client = server.client()
    try client.saveSession("kept-session")
    defer { client.signOut() }
    let _: Empty = try await client.fetch("api/sessions")
    XCTAssertEqual(client.vault.read(), "kept-session")
  }
}

/// Answers a request for /start with a redirect to /next, and /next with 200.
final class RedirectProtocol: URLProtocol, @unchecked Sendable {
  static let followed = HostLog()

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    let url = request.url!
    if url.path == "/start" {
      let next = URL(string: "/next", relativeTo: url)!.absoluteURL
      let response = HTTPURLResponse(
        url: url, statusCode: 302, httpVersion: nil, headerFields: ["Location": next.absoluteString])!
      client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: next), redirectResponse: response)
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      client?.urlProtocol(self, didLoad: Data("{}".utf8))
      client?.urlProtocolDidFinishLoading(self)
      return
    }
    Self.followed.mark(url.host ?? "")
    let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: Data("{}".utf8))
    client?.urlProtocolDidFinishLoading(self)
  }
  override func stopLoading() {}
}

final class HostLog: Sendable {
  private let hosts = OSAllocatedUnfairLock(initialState: Set<String>())
  func mark(_ host: String) { _ = hosts.withLock { $0.insert(host) } }
  func contains(_ host: String) -> Bool { hosts.withLock { $0.contains(host) } }
}

/// The app does not follow redirects in AMATE's answers; a redirect is a failed request (RD-71).
@MainActor
final class RedirectTests: XCTestCase {
  func testARedirectIsNotFollowedAndFails() async throws {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [RedirectProtocol.self]
    let host = "\(UUID().uuidString.lowercased()).example"
    let client = APIClient(baseURL: URL(string: "https://\(host)")!, configuration: configuration)
    do {
      let _: Empty = try await client.fetch("start")
      XCTFail("A redirect must fail the request")
    } catch {}
    XCTAssertFalse(RedirectProtocol.followed.contains(host))
  }
}
