import XCTest

@testable import Amate

@MainActor
private final class OpenedPages {
  var urls: [URL] = []

  /// Records the page the browser sheet would open, then fails to open it.
  var authentication: WebAuthentication {
    WebAuthentication { url, _ in
      self.urls.append(url)
      return .init(start: { false }, cancel: {})
    }
  }
}

/// Connecting an app opens only HTTPS pages on connect.composio.dev or app.composio.dev, and
/// takes the answer only from qm://connection/callback with the state it sent, returning only to
/// the workspace's own pages (RD-76).
@MainActor
final class AppConnectionTests: XCTestCase {
  private func connect(to address: String) async throws -> (opened: [URL], error: String?) {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/composio/authorize", #"{"url":"\#(address)","accountId":"ca_1"}"#)
    let client = server.client()
    try client.saveSession("connect-session")
    defer { client.signOut() }
    let pages = OpenedPages()
    let model = ConnectedAppsModel(
      client: client, authorization: ConnectionAuthorization(authentication: pages.authentication))
    await model.connect(NativeToolkit(id: "github", name: "GitHub", description: ""))
    XCTAssertEqual(server.calls(to: "POST /api/composio/authorize").count, 1)
    return (pages.urls, model.error)
  }

  func testOnlyComposioHTTPSPagesAreOpened() async throws {
    for address in ["https://connect.composio.dev/link/one", "https://app.composio.dev/link/one"] {
      let (opened, _) = try await connect(to: address)
      XCTAssertEqual(opened.map(\.absoluteString), [address])
    }
    for address in [
      "https://evil.example/link/one", "http://connect.composio.dev/link/one",
      "https://connect.composio.dev:8443/link/one", "https://connect.composio.dev.evil.example/link",
      "https://composio.dev/link/one",
    ] {
      let (opened, error) = try await connect(to: address)
      XCTAssertEqual(opened, [], address)
      XCTAssertEqual(error, "Invalid app authorization destination.", address)
    }
  }
}

/// Adapted from upstream/qm-ios/QMTests/ConnectionAuthorizationTests.swift (RD-76).
@MainActor
final class ConnectionAnswerTests: XCTestCase {
  let base = URL(string: "https://qm.example")!
  let state = String(repeating: "s", count: 43)

  private func request(_ target: String) throws -> ConnectionRequest {
    try ConnectionRequest(
      body: [
        "authorizeUrl": "https://connect.composio.dev/link", "state": state, "returnTo": target,
      ], base: base)
  }

  private func callback(_ target: String, state: String? = nil, address: String = "qm://connection/callback")
    -> URL
  {
    var parts = URLComponents(string: address)!
    parts.queryItems = [
      .init(name: "state", value: state ?? self.state), .init(name: "returnTo", value: target),
    ]
    return parts.url!
  }

  func testTheAnswerReturnsToTheWorkspacesOwnPages() throws {
    for target in ["/", "/settings", "/keychain", "/s/conversation_1"] {
      XCTAssertEqual(try request(target).result(callback(target + "?status=success")), target + "?status=success")
    }
  }

  func testAnAnswerWithAnotherStateIsRefused() throws {
    let request = try self.request("/settings?composioReturn=x")
    XCTAssertThrowsError(
      try request.result(callback("/settings?composioReturn=x", state: String(repeating: "t", count: 43))))
  }

  func testAnAnswerFromAnotherAddressIsRefused() throws {
    let request = try self.request("/settings")
    for address in [
      "qm://auth/callback", "qm-desktop://connection/callback", "https://connection/callback",
      "qm://connection/other", "qm://user@connection/callback",
    ] {
      XCTAssertThrowsError(try request.result(callback("/settings", address: address)), address)
    }
  }

  func testOtherDestinationsAreRefused() throws {
    let request = try self.request("/settings")
    for target in [
      "https://evil.example/settings", "//evil.example/settings", "/auth/login", "/api/turn",
      "/keychain", "/settings#fragment",
    ] {
      XCTAssertThrowsError(try request.result(callback(target)), target)
    }
    for target in ["//evil.example", "/api/turn", "/auth/login", "/settings\\evil", "https://evil.example/"] {
      XCTAssertThrowsError(try self.request(target), target)
    }
  }
}

/// Logos of apps to connect come only from https://logos.composio.dev/api/<name>, without the
/// portal session (RD-78). Adapted from upstream/qm-ios/QMTests/NativeConnectedAppsTests.swift.
@MainActor
final class AppLogoTests: XCTestCase {
  func testOnlyLogosFromTheLogoServiceAreFetched() throws {
    let logos = [
      "https://logos.composio.dev/api/hubspot", "https://logos.composio.dev/api/google_drive-2",
      "https://evil.example/api/hubspot", "http://logos.composio.dev/api/hubspot",
      "https://logos.composio.dev/api/hubspot?next=1", "https://logos.composio.dev/other/hubspot",
      "https://logos.composio.dev:8443/api/hubspot", "https://logos.composio.dev/api/Hub Spot",
    ].map { NativeToolkit(id: "app", name: "App", description: "", logoUrl: $0).logo?.absoluteString }
    XCTAssertEqual(
      logos,
      [
        "https://logos.composio.dev/api/hubspot", "https://logos.composio.dev/api/google_drive-2",
        nil, nil, nil, nil, nil, nil,
      ])
  }

  /// Logos are fetched with the shared URLSession; the portal session never reaches its cookies.
  func testThePortalSessionIsNotInTheSharedCookies() async throws {
    struct Empty: Decodable {}
    let server = NativeRouteProtocol.Server()
    server.state.withLock {
      $0.replies["GET /api/sessions"] = [
        .init(body: "{}", headers: ["Set-Cookie": "portal_session=renewed-session; Path=/; HttpOnly"])
      ]
    }
    let client = server.client()
    try client.saveSession("first-session")
    defer { client.signOut() }
    let _: Empty = try await client.fetch("api/sessions")
    XCTAssertEqual(client.vault.read(), "renewed-session")

    let shared = HTTPCookieStorage.shared.cookies ?? []
    XCTAssertFalse(shared.contains { $0.name == "portal_session" })
    XCTAssertTrue(HTTPCookieStorage.shared.cookies(for: client.baseURL)?.isEmpty ?? true)
  }
}
