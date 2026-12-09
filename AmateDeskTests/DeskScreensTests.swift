import AppKit
import XCTest

@testable import AmateDesk

@MainActor
final class DeskScreensTests: XCTestCase {
  private var folder: URL!

  override func setUp() async throws {
    folder = FileManager.default.temporaryDirectory.appending(path: "DeskScreensTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  }

  override func tearDown() async throws {
    try? FileManager.default.removeItem(at: folder)
  }

  private func app(_ name: String, bundleID: String) throws -> URL {
    let url = folder.appending(path: "\(name).app")
    try FileManager.default.createDirectory(at: url.appending(path: "Contents"), withIntermediateDirectories: true)
    let info: NSDictionary = ["CFBundleIdentifier": bundleID, "CFBundleName": name, "CFBundlePackageType": "APPL"]
    try info.write(to: url.appending(path: "Contents/Info.plist"))
    return url
  }

  func testTheIndicatorStaysOutOfScreenPictures() throws {
    let indicator = DeskIndicator {}
    indicator.show("Numbers")
    let panel = try XCTUnwrap(indicator.panel)
    XCTAssertEqual(panel.sharingType, .none)
    XCTAssertTrue(panel.isVisible)
    XCTAssertGreaterThanOrEqual(panel.level.rawValue, NSWindow.Level.statusBar.rawValue)
    indicator.hide()
    XCTAssertFalse(panel.isVisible)
  }

  /// The test host has neither Accessibility nor Input Monitoring.
  func testTheStopKeyIsSetWithoutPermissions() {
    let key = DeskStopKey {}
    key.register()
    defer { key.unregister() }
    XCTAssertEqual(key.status, OSStatus(noErr))
  }

  func testAnAppIsListedWithItsBundleIDAndPath() throws {
    let url = try app("Numbers", bundleID: "com.apple.iWork.Numbers")
    XCTAssertEqual(
      DeskModel.choice(forAppAt: url),
      .add(.init(name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: url.standardizedFileURL.path)))
  }

  func testFinderCannotBeChosen() throws {
    guard case .refuse = DeskModel.choice(forAppAt: try app("Finder", bundleID: "com.apple.finder")) else {
      return XCTFail("Finder was allowed")
    }
  }

  func testABrowserIsListedOnlyAfterAWarning() throws {
    guard case .warn = DeskModel.choice(forAppAt: try app("Safari", bundleID: "com.apple.Safari")) else {
      return XCTFail("Safari was not warned about")
    }
  }

  func testResumingInAMATEDeskEndsThePause() async throws {
    let url = folder.appending(path: "settings.json")
    try DeskSettings(paused: true).save(to: url)
    let model = DeskModel(settingsURL: url)
    XCTAssertTrue(model.settings.paused)
    await model.resume()
    XCTAssertFalse(DeskSettings.load(from: url).paused)
  }

  /// The runner keeps a stop's pause in memory too; resuming in AMATE Desk ends both.
  func testResumingAlsoEndsThePauseTheRunnerHolds() async throws {
    let url = folder.appending(path: "settings.json")
    try DeskSettings().save(to: url)
    let runner = DeskRunner(settingsURL: url)
    await runner.stop()
    let model = DeskModel(settingsURL: url)
    model.runner = runner
    model.pauseHeld = true
    XCTAssertTrue(model.isPaused)
    await model.resume()
    let held = await runner.paused
    XCTAssertFalse(held)
    XCTAssertFalse(model.isPaused)
  }
}
