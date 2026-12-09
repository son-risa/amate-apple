import XCTest

@testable import Amate

final class DeskLinkClientTests: XCTestCase {
  func testNoAnswerMeansUnreachable() {
    XCTAssertEqual(DeskLinkClient.state(for: nil), .unreachable)
  }

  func testAMissingPermissionNeedsSettingUp() {
    let status = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: false, inputMonitoring: true),
      runsInBackground: true)
    XCTAssertEqual(DeskLinkClient.state(for: status), .needsSetup(status))
  }

  func testEverythingGrantedIsReady() {
    let status = DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: true, screenRecording: true, inputMonitoring: true),
      runsInBackground: true)
    XCTAssertEqual(DeskLinkClient.state(for: status), .ready(status))
  }

  /// CI's unsigned build has no team, so there is no service to look up.
  func testWithoutATeamNothingIsAsked() async {
    let status = await DeskLinkClient.fetchStatus(team: "")
    XCTAssertNil(status)
  }
}
