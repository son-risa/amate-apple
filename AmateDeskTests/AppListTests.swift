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
      "org.keepassxc.KeePassXC", "me.proton.pass.electron", "net.kovidgoyal.kitty", "com.apple.ActivityMonitor",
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

  /// A change made to a damaged file starts from an empty list that stays paused.
  func testAChangeToADamagedSettingsFileStaysPaused() throws {
    let url = temporaryURL()
    addTeardownBlock {
      try? FileManager.default.removeItem(at: url.appendingPathExtension("damaged"))
      try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + ".lock"))
    }
    try Data("{not json".utf8).write(to: url)
    let changed = try DeskSettings.update(at: url) {
      try? $0.apps.add(.init(name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: "/Applications/Numbers.app"))
    }
    XCTAssertTrue(changed.paused)
    XCTAssertTrue(DeskSettings.load(from: url).paused)
    XCTAssertEqual(DeskSettings.load(from: url).apps.entries.map(\.bundleID), ["com.apple.iWork.Numbers"])
  }

  /// A file that cannot be read is not taken for a damaged one: it stays, and the change fails.
  func testASettingsFileThatCannotBeReadIsLeftWhereItIs() throws {
    let url = temporaryURL()
    addTeardownBlock { try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + ".lock")) }
    try DeskSettings().save(to: url)
    try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: url.path)
    defer { try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path) }
    XCTAssertThrowsError(try DeskSettings.update(at: url) { $0.paused = true })
    XCTAssertFalse(FileManager.default.fileExists(atPath: url.appendingPathExtension("damaged").path))
    XCTAssertTrue(DeskSettings.load(from: url).paused)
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
