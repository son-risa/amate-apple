import AppKit
import ApplicationServices
import IOKit.hid
import XCTest

@testable import Amate

/// AMATE lives in the menu bar, and its shortcut works from any app without extra permissions.
@MainActor
final class MenuBarTests: XCTestCase {
  func testTheAppStaysOutOfTheDock() {
    XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool, true)
    XCTAssertEqual(NSApplication.shared.activationPolicy(), .accessory)
  }

  func testSignedInTheMenuNamesThePersonAndOffersAskSignOutAndQuit() {
    let items = AccountMenu.items(for: .signedIn(name: "Alice Example"))
    XCTAssertEqual(items.first, .name("Alice Example"))
    for item: AccountMenu.Item in [.ask, .signOut, .quit] {
      XCTAssertTrue(items.contains(item), "\(item)")
    }
    XCTAssertEqual(items.last, .quit)
  }

  /// Under AMATE Desk's state: when it was last checked and why it is not offered, then the check itself.
  func testTheMenuShowsWhenAMATEDeskWasCheckedBeforeTheCheck() {
    for status: MacAccount.Status in [.signedOut, .signedIn(name: nil)] {
      let items = AccountMenu.items(for: status)
      let desk = items.firstIndex(of: .desk) ?? items.endIndex
      XCTAssertEqual(Array(items[desk...].prefix(4)), [.desk, .deskChecked, .deskJournal, .checkDesk])
    }
  }

  /// The test host is not granted either permission, so a shortcut that needed one would fail here.
  func testTheShortcutIsSetWithoutAccessibilityOrInputMonitoring() throws {
    try XCTSkipIf(
      AXIsProcessTrusted() || IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted,
      "This Mac granted the permissions, so the test cannot tell whether the shortcut needs them.")
    let hotKey = HotKey(defaults: UserDefaults(suiteName: "AmateMacTests.\(UUID())")!)
    hotKey.register()
    defer { hotKey.unregister() }
    XCTAssertNil(hotKey.failure)
    XCTAssertFalse(AXIsProcessTrusted())
    XCTAssertNotEqual(IOHIDCheckAccess(kIOHIDRequestTypeListenEvent), kIOHIDAccessTypeGranted)
  }
}
