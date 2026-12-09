import AppKit
import XCTest

@testable import Amate

/// The welcome window points to the menu bar icon when it may be out of sight.
@MainActor
final class MacAppDelegateTests: XCTestCase {
  func testStartingSignedOutOpensTheWelcomeWindow() {
    XCTAssertTrue(MacAppDelegate.opensWelcomeAtLaunch(hasSession: false, isTestHost: false))
  }

  func testStartingSignedInLeavesTheWelcomeWindowClosed() {
    XCTAssertFalse(MacAppDelegate.opensWelcomeAtLaunch(hasSession: true, isTestHost: false))
  }

  func testTheTestHostLeavesTheWelcomeWindowClosed() {
    XCTAssertFalse(MacAppDelegate.opensWelcomeAtLaunch(hasSession: false, isTestHost: true))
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
