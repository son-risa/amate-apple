import XCTest

@testable import Amate

/// The menu bar app's sign-in state follows the session in the keychain and AMATE's /me.
@MainActor
final class MacAccountTests: XCTestCase {
  private func makeAccount(_ server: NativeRouteProtocol.Server, session: String? = nil) throws -> MacAccount {
    if let session { try server.client().saveSession(session) }
    return MacAccount(baseURL: URL(string: "https://\(server.host)")!, configuration: server.configuration)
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
