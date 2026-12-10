import XCTest

@testable import AmateDesk

/// desk can type, click, listen to the microphone and transcribe. AMATE Desk may start it only to read.
final class DeskProcessTests: XCTestCase {
  /// desk's subcommands that only report or read. Adding a command to `DeskCommand` that starts any
  /// other (`act`, `serve`, `microphone`, `whisper`, `press-menu` …) fails here, so the change is
  /// reviewed with this list.
  /// `serve` takes any command on its input; `ReadPlanTests` checks the only lines AMATE Desk writes to it.
  private static let readingSubcommands: Set<String> = ["permissions", "serve"]

  func testEveryCommandOnlyReads() {
    for command in DeskCommand.allCases {
      let subcommand = command.arguments.first ?? ""
      XCTAssertTrue(Self.readingSubcommands.contains(subcommand), "\(command) starts desk \(subcommand)")
    }
  }

  func testTheCommandsAreExactlyThese() {
    XCTAssertEqual(DeskCommand.allCases.map(\.arguments), [["permissions"], ["serve"]])
  }

  /// desk's `--prompt` also asks for Input Monitoring, which AMATE Desk does not use.
  func testNoCommandAsksDeskForPermissions() {
    for command in DeskCommand.allCases {
      XCTAssertFalse(command.arguments.contains("--prompt"), "\(command) passes --prompt")
    }
  }

  func testDeskIsInTheApp() {
    XCTAssertTrue(FileManager.default.isExecutableFile(atPath: DeskProcess.executableURL.path))
  }

  /// Runs the desk in the app. On CI nothing is granted, so only the shape of the reply is checked.
  func testDeskReportsItsPermissions() async throws {
    _ = try await DeskProcess.permissions()
  }

  func testAMissingDeskIsReported() async {
    do {
      _ = try await DeskProcess.output(of: .permissions, desk: URL(fileURLWithPath: "/nonexistent/desk"))
      XCTFail("expected a failure")
    } catch {
      XCTAssertEqual(error as? DeskFailure, .missing)
    }
  }

  func testThePermissionsReplyIsRead() throws {
    let reply = Data(
      """
      {
        "type": "permissions",
        "accessibility": true,
        "screen_recording": false,
        "input_monitoring": true,
        "binary": "/Applications/AmateDesk.app/Contents/MacOS/desk",
        "help": "System Settings > Privacy & Security"
      }
      """.utf8)
    XCTAssertEqual(
      try DeskProcess.decodePermissions(reply), DeskPermissions(accessibility: true, screenRecording: false))
  }

  /// Input Monitoring is neither asked for nor needed: without it, the other two still make the app ready.
  func testInputMonitoringIsNotNeeded() throws {
    let reply = Data(
      #"{"type": "permissions", "accessibility": true, "screen_recording": true, "input_monitoring": false}"#.utf8)
    let permissions = try DeskProcess.decodePermissions(reply)
    XCTAssertTrue(permissions.allGranted)
    let status = DeskStatus(linkVersion: DeskLink.version, appVersion: "0.1.0", permissions: permissions, runsInBackground: true)
    XCTAssertTrue(status.isReady)
  }

  func testAnotherReplyIsRefused() {
    let reply = Data(#"{"type": "apps", "accessibility": true, "screen_recording": true, "input_monitoring": true}"#.utf8)
    XCTAssertThrowsError(try DeskProcess.decodePermissions(reply))
    XCTAssertThrowsError(try DeskProcess.decodePermissions(Data("not json".utf8)))
  }
}
