import AppKit
import XCTest

@testable import Amate

/// The welcome window points to the menu bar icon when it may be out of sight.
@MainActor
final class MacAppDelegateTests: XCTestCase {
  private static let launched = Notification(name: NSApplication.didFinishLaunchingNotification)

  private func makeDelegate(
    _ server: NativeRouteProtocol.Server, session: String? = nil, isTestHost: Bool = false, shown: Count
  ) throws -> MacAppDelegate {
    if let session { try server.client().saveSession(session) }
    let account = MacAccount(baseURL: URL(string: "https://\(server.host)")!, configuration: server.configuration)
    return MacAppDelegate(account: account, isTestHost: isTestHost) { shown.value += 1 }
  }

  func testStartingSignedOutOpensTheWelcomeWindow() {
    XCTAssertTrue(MacAppDelegate.opensWelcomeAtLaunch(hasSession: false))
  }

  func testStartingSignedInLeavesTheWelcomeWindowClosed() {
    XCTAssertFalse(MacAppDelegate.opensWelcomeAtLaunch(hasSession: true))
  }

  func testLaunchingWithoutASessionShowsTheWelcomeWindowOnce() async throws {
    let server = NativeRouteProtocol.Server()
    let shown = Count()
    let delegate = try makeDelegate(server, shown: shown)
    delegate.applicationDidFinishLaunching(Self.launched)
    XCTAssertEqual(shown.value, 1)
    await delegate.restoreTask?.value
    XCTAssertEqual(shown.value, 1)
    XCTAssertTrue(server.calls.isEmpty)
  }

  func testLaunchingAsTheTestHostShowsNothingAndStaysOffline() throws {
    let server = NativeRouteProtocol.Server()
    let shown = Count()
    let delegate = try makeDelegate(server, isTestHost: true, shown: shown)
    delegate.applicationDidFinishLaunching(Self.launched)
    XCTAssertEqual(shown.value, 0)
    XCTAssertNil(delegate.restoreTask)
  }

  func testAnExpiredSessionShowsTheWelcomeWindowAfterRestore() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /me", status: 401, "{}")
    let shown = Count()
    let delegate = try makeDelegate(server, session: "expired-session", shown: shown)
    defer { delegate.account.signOut() }
    delegate.applicationDidFinishLaunching(Self.launched)
    XCTAssertEqual(shown.value, 0)
    await delegate.restoreTask?.value
    XCTAssertEqual(delegate.account.status, .signedOut)
    XCTAssertEqual(shown.value, 1)
  }

  func testOpeningTheRunningAppAgainShowsTheWelcomeWindowOnce() {
    let shown = Count()
    let delegate = MacAppDelegate(
      account: MacAccount(baseURL: URL(string: "https://welcome.invalid")!), isTestHost: false
    ) { shown.value += 1 }
    XCTAssertFalse(delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false))
    XCTAssertEqual(shown.value, 1)
  }

  func testTheWelcomeTextIsInJapanese() throws {
    let ja = try XCTUnwrap(Bundle.main.path(forResource: "ja", ofType: "lproj").flatMap(Bundle.init(path:)))
    XCTAssertEqual(
      ja.localizedString(forKey: "AMATE is in the menu bar", value: nil, table: nil), "AMATE はメニューバーにいます")
  }
}

@MainActor
private final class Count {
  var value = 0
}
