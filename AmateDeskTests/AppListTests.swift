import XCTest

@testable import AmateDesk

final class AppListTests: XCTestCase {
  private func temporaryURL() -> URL {
    let url = FileManager.default.temporaryDirectory.appending(path: "AppListTests-\(UUID().uuidString).json")
    addTeardownBlock { try? FileManager.default.removeItem(at: url) }
    return url
  }

  func testTheseAppsCanNeverBeListed() {
    for bundleID in [
      "com.apple.finder", "COM.APPLE.FINDER", "com.apple.Terminal", "com.apple.systempreferences",
      "com.apple.keychainaccess", "com.apple.shortcuts", "com.apple.ScriptEditor2", "com.apple.Automator",
      DeskLink.amateBundleIdentifier, DeskLink.deskBundleIdentifier,
    ] {
      var list = AppList()
      XCTAssertThrowsError(try list.add(.init(name: "x", bundleID: bundleID, path: "/Applications/x.app")), bundleID)
      XCTAssertTrue(list.entries.isEmpty)
    }
  }

  func testAnAppWithoutABundleIDCannotBeListed() {
    XCTAssertEqual(AppList.refusal(for: nil), .noBundleID)
    XCTAssertEqual(AppList.refusal(for: ""), .noBundleID)
    XCTAssertNil(AppList.refusal(for: "com.apple.iWork.Numbers"))
  }

  func testBrowsersMailAndMessagesAreWarnedButAllowed() throws {
    var list = AppList()
    for bundleID in ["com.apple.Safari", "com.apple.mail", "com.apple.MobileSMS"] {
      XCTAssertTrue(AppList.needsWarning(bundleID), bundleID)
      try list.add(.init(name: bundleID, bundleID: bundleID, path: "/Applications/x.app"))
    }
    XCTAssertFalse(AppList.needsWarning("com.apple.iWork.Numbers"))
    XCTAssertEqual(list.entries.count, 3)
  }

  func testAddingAnAppAgainKeepsTheNewPath() throws {
    var list = AppList()
    try list.add(.init(name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: "/Applications/Numbers.app"))
    try list.add(.init(name: "Numbers", bundleID: "com.apple.iwork.numbers", path: "/Applications/Old/Numbers.app"))
    XCTAssertEqual(list.entries.count, 1)
    XCTAssertEqual(list.entry(for: "com.apple.iWork.Numbers")?.path, "/Applications/Old/Numbers.app")
  }

  /// A list written by an older AMATE Desk may hold an app a newer one never lists.
  func testAnEntryThatBecameNeverListedDoesNotCount() throws {
    let url = temporaryURL()
    let json = #"{"paused":false,"apps":{"entries":[{"name":"Finder","bundleID":"com.apple.finder","path":"/System/Library/CoreServices/Finder.app"}]}}"#
    try Data(json.utf8).write(to: url)
    let settings = DeskSettings.load(from: url)
    XCTAssertEqual(settings.apps.entries.count, 1)
    XCTAssertNil(settings.apps.entry(for: "com.apple.finder"))
  }

  func testWithoutASettingsFileNothingIsListedAndNothingIsPaused() {
    let settings = DeskSettings.load(from: temporaryURL())
    XCTAssertFalse(settings.paused)
    XCTAssertTrue(settings.apps.entries.isEmpty)
  }

  func testADamagedSettingsFileCountsAsPausedWithNothingListed() throws {
    let url = temporaryURL()
    try Data("{not json".utf8).write(to: url)
    let settings = DeskSettings.load(from: url)
    XCTAssertTrue(settings.paused)
    XCTAssertTrue(settings.apps.entries.isEmpty)
  }

  func testThePauseIsKeptInTheFile() throws {
    let url = temporaryURL()
    var settings = DeskSettings()
    try settings.apps.add(.init(name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: "/Applications/Numbers.app"))
    settings.paused = true
    try settings.save(to: url)
    XCTAssertEqual(DeskSettings.load(from: url), settings)
  }
}
