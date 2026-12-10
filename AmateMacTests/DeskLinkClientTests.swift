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

  /// CI's unsigned build has no team, so there is no service to look up.
  func testWithoutATeamNothingIsAsked() async {
    let status = await DeskLinkClient.fetchStatus(team: "")
    XCTAssertNil(status)
  }
}
