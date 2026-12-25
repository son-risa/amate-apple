import XCTest

@testable import Amate

final class DeskLinkClientTests: XCTestCase {
  func testNoAnswerMeansUnreachable() {
    XCTAssertEqual(DeskLinkClient.state(for: nil), .unreachable)
  }

  func testAMissingPermissionNeedsSettingUp() {
    let status = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: false),
      runsInBackground: true)
    XCTAssertEqual(DeskLinkClient.state(for: status), .needsSetup(status))
  }

  func testEverythingGrantedIsReady() {
    let status = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: true),
      runsInBackground: true)
    XCTAssertEqual(DeskLinkClient.state(for: status), .ready(status))
  }

  /// No answer is told apart by whether AMATE Desk is installed at all.
  @MainActor
  func testNoAnswerSaysWhetherAMATEDeskIsInstalled() async {
    let missing = DeskLinkClient(fetch: { nil }, isInstalled: { false })
    await missing.refresh()
    XCTAssertEqual(missing.state, .notInstalled)
    let silent = DeskLinkClient(fetch: { nil }, isInstalled: { true })
    await silent.refresh()
    XCTAssertEqual(silent.state, .unreachable)
  }

  /// The menu shows that a check is under way, and when the last one ended.
  @MainActor
  func testACheckShowsWhileItRunsAndWhenItEnded() async throws {
    let client = DeskLinkClient(
      fetch: {
        try? await Task.sleep(for: .milliseconds(500))
        return nil
      }, isInstalled: { true })
    XCTAssertNil(client.lastChecked)
    let before = Date()
    let check = Task { await client.refresh() }
    try await Task.sleep(for: .milliseconds(100))
    XCTAssertTrue(client.isChecking)
    await check.value
    XCTAssertFalse(client.isChecking)
    XCTAssertGreaterThanOrEqual(try XCTUnwrap(client.lastChecked), before)
  }

  /// A check that ends first does not clear the sign of one still running, and an older answer arriving
  /// late does not replace a newer one.
  @MainActor
  func testOverlappingChecksShowTheNewestAnswerAndRunUntilBothEnd() async throws {
    let ready = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: true), runsInBackground: true)
    let calls = Calls()
    let client = DeskLinkClient(
      fetch: {
        if calls.next() == 1 {
          try? await Task.sleep(for: .milliseconds(800))
          return nil
        }
        try? await Task.sleep(for: .milliseconds(100))
        return ready
      }, isInstalled: { true })
    let older = Task { await client.refresh() }
    try await Task.sleep(for: .milliseconds(100))
    await client.refresh()
    XCTAssertTrue(client.isChecking)
    XCTAssertEqual(client.state, .ready(ready))
    await older.value
    XCTAssertFalse(client.isChecking)
    XCTAssertEqual(client.state, .ready(ready))
  }

  /// Stop AMATE Desk Reading is offered only while AMATE Desk is ready.
  @MainActor
  func testStopIsOfferedOnlyWhenReady() async {
    let ready = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: true), runsInBackground: true)
    let notReady = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: false), runsInBackground: true)
    let unchecked = DeskLinkClient(fetch: { ready }, isInstalled: { true })
    XCTAssertFalse(unchecked.offersStop)
    for (status, installed, offered) in [(ready, true, true), (notReady, true, false), (nil, true, false), (nil, false, false)] {
      let client = DeskLinkClient(fetch: { status }, isInstalled: { installed })
      await client.refresh()
      XCTAssertEqual(client.offersStop, offered, "\(client.state)")
    }
  }

  /// The stop asks AMATE Desk to stop and then checks again, so the menu shows how it stands after.
  @MainActor
  func testStoppingAsksAMATEDeskThenChecksAgain() async {
    let ready = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: true), runsInBackground: true)
    let log = Log()
    let client = DeskLinkClient(
      fetch: {
        log.add("status")
        return ready
      }, isInstalled: { true },
      sendStop: {
        log.add("stop")
        return true
      })
    await client.refresh()
    await client.stopReading()
    XCTAssertEqual(log.entries, ["status", "stop", "status"])
    XCTAssertNotNil(client.lastChecked)
  }

  /// Without a team there is no AMATE Desk to ask, so the stop is not confirmed.
  func testWithoutATeamTheStopIsNotConfirmed() async {
    let stopped = await DeskLinkClient.stop(team: "")
    XCTAssertFalse(stopped)
  }

  /// CI's unsigned build has no team, so there is no service to look up.
  func testWithoutATeamNothingIsAsked() async {
    let status = await DeskLinkClient.fetchStatus(team: "")
    XCTAssertNil(status)
  }
}

private final class Calls: @unchecked Sendable {
  private let lock = NSLock()
  private var count = 0

  func next() -> Int {
    lock.withLock {
      count += 1
      return count
    }
  }
}

private final class Log: @unchecked Sendable {
  private let lock = NSLock()
  private var items: [String] = []

  func add(_ item: String) {
    lock.withLock { items.append(item) }
  }

  var entries: [String] { lock.withLock { items } }
}
