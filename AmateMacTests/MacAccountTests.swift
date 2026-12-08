import XCTest

@testable import Amate

/// The menu bar app's sign-in state follows the session in the keychain and AMATE's /me.
@MainActor
final class MacAccountTests: XCTestCase {
  private func makeAccount(
    _ server: NativeRouteProtocol.Server, session: String? = nil, browser: WebAuthentication.Factory? = nil
  ) throws -> MacAccount {
    if let session { try server.client().saveSession(session) }
    return MacAccount(
      baseURL: URL(string: "https://\(server.host)")!, configuration: server.configuration,
      signIn: SignIn(authentication: WebAuthentication(callbackScheme: "qm-desktop", factory: browser)))
  }

  /// A browser that returns to the app with the sign-in page's own state and a code.
  nonisolated private static func returningBrowser(_ url: URL, _ completion: @escaping WebAuthentication.Completion)
    -> WebAuthentication.Browser
  {
    let state = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?
      .first { $0.name == "state" }?.value ?? ""
    var parts = URLComponents(string: "qm-desktop://auth/callback")!
    parts.queryItems = [.init(name: "state", value: state), .init(name: "code", value: "code")]
    let callback = parts.url
    return .init(
      start: {
        completion(callback, nil)
        return true
      }, cancel: {})
  }

  func testCancellingSignInReturnsToSignedOutWithoutAnError() async throws {
    let server = NativeRouteProtocol.Server()
    let account = try makeAccount(server) { _, _ in .init(start: { true }, cancel: {}) }
    account.signIn()
    XCTAssertEqual(account.status, .signingIn)
    let task = try XCTUnwrap(account.signInTask)
    account.cancelSignIn()
    await task.value
    XCTAssertEqual(account.status, .signedOut)
    XCTAssertNil(account.failure)
    XCTAssertFalse(account.client.hasSession)
  }

  func testAFailedBrowserSignInShowsTheError() async throws {
    let server = NativeRouteProtocol.Server()
    let account = try makeAccount(server) { _, completion in
      .init(
        start: {
          completion(nil, NSError(domain: "AmateMacTests", code: 1))
          return true
        }, cancel: {})
    }
    account.signIn()
    await account.signInTask?.value
    XCTAssertEqual(account.status, .signedOut)
    XCTAssertNotNil(account.failure)
    XCTAssertFalse(account.client.hasSession)
  }

  func testARedeemedCodeSignsInWithTheName() async throws {
    let server = NativeRouteProtocol.Server()
    server.state.withLock {
      $0.replies["POST /auth/desktop/redeem"] = [
        .init(body: #"{"ok":true}"#, headers: ["Set-Cookie": "portal_session=new-session; Path=/; Secure; HttpOnly"])
      ]
    }
    server.reply("GET /me", #"{"user":"bob","displayName":null}"#)
    let account = try makeAccount(server, browser: Self.returningBrowser)
    defer { account.signOut() }
    account.signIn()
    await account.signInTask?.value
    XCTAssertEqual(account.status, .signedIn(name: "bob"))
    XCTAssertNil(account.failure)
    XCTAssertEqual(account.client.vault.read(), "new-session")
  }

  func testAnsweredMeSignsIn() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /me", #"{"user":"alice","displayName":"Alice Example"}"#)
    let account = try makeAccount(server, session: "mac-session")
    defer { account.signOut() }
    XCTAssertEqual(account.status, .signedIn(name: nil))
    await account.restore()
    XCTAssertEqual(account.status, .signedIn(name: "Alice Example"))
    XCTAssertEqual(server.calls(to: "GET /me").first?.headers["Cookie"], "portal_session=mac-session")
  }

  func testUnauthorizedMeSignsOutAndDropsTheKeychainItem() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /me", status: 401, "{}")
    let account = try makeAccount(server, session: "expired-session")
    defer { account.signOut() }
    await account.restore()
    XCTAssertEqual(account.status, .signedOut)
    XCTAssertFalse(account.client.hasSession)
    XCTAssertNil(account.client.vault.read())
  }

  func testSignOutDropsTheSession() throws {
    let server = NativeRouteProtocol.Server()
    let account = try makeAccount(server, session: "kept-session")
    account.signOut()
    XCTAssertEqual(account.status, .signedOut)
    XCTAssertFalse(account.client.hasSession)
    XCTAssertNil(account.client.vault.read())
  }

  func testWithoutASessionRestoreStaysOffline() async throws {
    let server = NativeRouteProtocol.Server()
    let account = try makeAccount(server)
    await account.restore()
    XCTAssertEqual(account.status, .signedOut)
    XCTAssertTrue(server.calls.isEmpty)
  }
}

final class MacBundleTests: XCTestCase {
  func testTheAppIsTranslatedIntoJapanese() {
    XCTAssertTrue(Bundle.main.localizations.contains("ja"), "\(Bundle.main.localizations)")
  }
}
