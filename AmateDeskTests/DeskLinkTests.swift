import Security
import XCTest

@testable import AmateDesk

final class DeskLinkTests: XCTestCase {
  private let team = "ABCDE12345"

  func testTheServiceIsInTheAppGroup() {
    XCTAssertTrue(DeskLink.serviceName(team: team).hasPrefix(DeskLink.appGroup(team: team) + "."))
    XCTAssertTrue(DeskLink.appGroup(team: team).hasPrefix(team + "."))
  }

  func testTheRequirementsAreValid() {
    for text in [DeskLink.amateRequirement(team: team), DeskLink.deskRequirement(team: team)] {
      var requirement: SecRequirement?
      XCTAssertEqual(SecRequirementCreateWithString(text as CFString, [], &requirement), errSecSuccess, text)
      XCTAssertTrue(text.contains(#"certificate leaf[subject.OU] = "\#(team)""#), text)
    }
  }

  /// AMATE Desk 0.1.0 asked only for the App Store's certificate and turned TestFlight's AMATE away.
  /// Compared whole: a lost parenthesis would let any app TestFlight signs through.
  func testTheAMATERequirementIsExactlyThis() {
    XCTAssertEqual(
      DeskLink.amateRequirement(team: team),
      #"identifier "jp.co.sonrisa.amate" and anchor apple generic and ((("#
        + #"certificate leaf[field.1.2.840.113635.100.6.1.9] or "#
        + #"certificate leaf[field.1.2.840.113635.100.6.1.25.1]) and "#
        + #"entitlement["com.apple.developer.team-identifier"] = "ABCDE12345") or "#
        + #"certificate leaf[subject.OU] = "ABCDE12345")"#)
  }

  /// Compared whole: AMATE asks for exactly this before it reads AMATE Desk's reply.
  func testTheDeskRequirementIsExactlyThis() {
    XCTAssertEqual(
      DeskLink.deskRequirement(team: team),
      #"identifier "jp.co.sonrisa.amate.desk" and anchor apple generic and certificate leaf[subject.OU] = "ABCDE12345""#)
  }

  func testEachRequirementNamesItsApp() {
    XCTAssertTrue(DeskLink.amateRequirement(team: team).hasPrefix(#"identifier "jp.co.sonrisa.amate" "#))
    XCTAssertTrue(DeskLink.deskRequirement(team: team).hasPrefix(#"identifier "jp.co.sonrisa.amate.desk" "#))
  }

  func testWithoutATeamThereIsNoListener() {
    XCTAssertNil(DeskLinkListener(team: "", runner: DeskRunner()) { Self.status(ready: true) })
  }

  func testTheStatusReplyRoundTrips() throws {
    let status = Self.status(ready: true)
    XCTAssertEqual(try JSONDecoder().decode(DeskStatus.self, from: JSONEncoder().encode(status)), status)
  }

  /// An AMATE Desk from before the read steps sends no pause or list; its status is still read.
  func testAnOlderStatusIsStillRead() throws {
    let data = Data(#"{"linkVersion":1,"appVersion":"0.1.0","runsInBackground":true}"#.utf8)
    let status = try JSONDecoder().decode(DeskStatus.self, from: data)
    XCTAssertEqual(status.linkVersion, 1)
    XCTAssertFalse(status.paused)
    XCTAssertFalse(status.pauseNotSaved)
    XCTAssertEqual(status.listedApps, [])
    XCTAssertFalse(status.isReady)
  }

  func testTheStatusReplyIsSent() async throws {
    let export = DeskLinkExport(runner: DeskRunner()) { Self.status(ready: true) }
    let data = await withCheckedContinuation { continuation in
      export.status { continuation.resume(returning: $0) }
    }
    XCTAssertEqual(try JSONDecoder().decode(DeskStatus.self, from: data), Self.status(ready: true))
  }

  func testReadyNeedsEveryPermissionAndTheBackground() {
    XCTAssertTrue(Self.status(ready: true).isReady)
    var status = Self.status(ready: true)
    status.runsInBackground = false
    XCTAssertFalse(status.isReady)
    status = Self.status(ready: true)
    status.permissions?.screenRecording = false
    XCTAssertFalse(status.isReady)
    status = Self.status(ready: true)
    status.permissions?.accessibility = false
    XCTAssertFalse(status.isReady)
    status = Self.status(ready: true)
    status.permissions = nil
    XCTAssertFalse(status.isReady)
    status = Self.status(ready: true)
    status.linkVersion = DeskLink.version + 1
    XCTAssertFalse(status.isReady)
  }

  func testOnlyTheApplicationsFoldersCount() {
    XCTAssertTrue(BackgroundAgent.isInApplications(URL(fileURLWithPath: "/Applications/AmateDesk.app")))
    XCTAssertTrue(
      BackgroundAgent.isInApplications(URL(fileURLWithPath: NSHomeDirectory() + "/Applications/AmateDesk.app")))
    XCTAssertFalse(
      BackgroundAgent.isInApplications(URL(fileURLWithPath: NSHomeDirectory() + "/Downloads/AmateDesk.app")))
    XCTAssertFalse(BackgroundAgent.isInApplications(URL(fileURLWithPath: "/Applications/../tmp/AmateDesk.app")))
  }

  /// The agent's property list, written by scripts/embed-desk.sh, starts the app as the agent.
  func testTheAgentPropertyListIsInTheApp() throws {
    let url = Bundle.main.bundleURL.appending(path: "Contents/Library/LaunchAgents/\(DeskLink.agentLabel).plist")
    let plist = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: Any])
    XCTAssertEqual(plist["Label"] as? String, DeskLink.agentLabel)
    XCTAssertEqual(plist["BundleProgram"] as? String, "Contents/MacOS/AmateDesk")
    XCTAssertEqual(plist["ProgramArguments"] as? [String], ["AmateDesk", BackgroundAgent.agentArgument])
    let services = try XCTUnwrap(plist["MachServices"] as? [String: Bool])
    XCTAssertEqual(services.count, 1)
    XCTAssertTrue(services.keys.allSatisfy { $0.hasSuffix("jp.co.sonrisa.amate.desk") })
  }

  private static func status(ready: Bool) -> DeskStatus {
    DeskStatus(
      linkVersion: DeskLink.version, appVersion: "0.1.0",
      permissions: DeskPermissions(accessibility: ready, screenRecording: ready),
      runsInBackground: ready)
  }
}
