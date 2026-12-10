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

  /// A stop while the resume is written keeps the runner paused, and the menu must go on showing it paused.
  func testAStopDuringAResumeStillShowsPaused() async throws {
    let url = folder.appending(path: "settings.json")
    try DeskSettings().save(to: url)
    let gate = WriteGate()
    let stopped = XCTestExpectation(description: "both stops paused")
    stopped.expectedFulfillmentCount = 2
    let runner = DeskRunner(settingsURL: url, onPause: { stopped.fulfill() }, beforeWrite: gate.pass)
    await runner.stop()
    let model = DeskModel(settingsURL: url)
    model.runner = runner
    model.pauseHeld = true
    gate.arm()
    let resume = Task { await model.resume() }
    await fulfillment(of: [gate.held], timeout: 5)
    let stop = Task { await runner.stop() }
    await fulfillment(of: [stopped], timeout: 5)
    gate.open()
    await resume.value
    await stop.value
    XCTAssertFalse(model.settings.paused)
    XCTAssertTrue(model.isPaused)
  }

  func testTheIndicatorAndTheStopKeyBothStop() async throws {
    for which in ["indicator", "key"] {
      let url = folder.appending(path: "settings-\(which).json")
      let runner = DeskRunner(settingsURL: url)
      let model = DeskModel(settingsURL: url)
      let (indicator, key) = DeskAppDelegate.stopControls(runner: runner, model: model)
      if which == "indicator" { indicator.stop() } else { key.onPress() }
      for _ in 0..<50 where !model.settings.paused {
        try await Task.sleep(for: .milliseconds(100))
      }
      XCTAssertTrue(model.settings.paused, which)
      let held = await runner.paused
      XCTAssertTrue(held, which)
    }
  }

  /// The key is already taken (here by another DeskStopKey), so the menu must not offer it.
  func testAStopKeyThatCannotBeSetSaysSo() {
    let first = DeskStopKey {}
    first.register()
    defer { first.unregister() }
    let second = DeskStopKey {}
    second.register()
    defer { second.unregister() }
    XCTAssertTrue(first.isRegistered)
    XCTAssertFalse(second.isRegistered)
    XCTAssertNotEqual(second.status, OSStatus(noErr))
  }

  /// What the window shows goes back to the file, so it never shows an app as removed that AMATE can still read.
  func testARemovalThatCannotBeSavedIsUndoneAndSaid() async throws {
    let locked = folder.appending(path: "locked")
    try FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true)
    let url = locked.appending(path: "settings.json")
    var settings = DeskSettings()
    try settings.apps.add(.init(name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: "/Applications/Numbers.app"))
    try settings.save(to: url)
    try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: locked.path)
    defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path) }
    let model = DeskModel(settingsURL: url)
    await model.remove(bundleID: "com.apple.iWork.Numbers")
    XCTAssertEqual(model.settings.apps.entries.map(\.bundleID), ["com.apple.iWork.Numbers"])
    XCTAssertNotNil(model.saveFailure)
  }

  /// A damaged file is kept beside the new one, and the list starts empty rather than from a guess.
  func testADamagedSettingsFileIsKeptAside() async throws {
    let url = folder.appending(path: "settings.json")
    try Data("{".utf8).write(to: url)
    let model = DeskModel(settingsURL: url)
    XCTAssertTrue(model.isPaused)
    await model.resume()
    XCTAssertNil(model.saveFailure)
    XCTAssertEqual(DeskSettings.load(from: url), DeskSettings())
    XCTAssertEqual(try Data(contentsOf: url.appendingPathExtension("damaged")), Data("{".utf8))
  }
}
