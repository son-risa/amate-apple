import XCTest

@testable import AmateDesk

/// desk can type, click, listen to the microphone and transcribe. AMATE Desk may start it only to read.
final class DeskProcessTests: XCTestCase {
  /// desk's subcommands that only report or read. Adding a command to `DeskCommand` that starts any
  /// other (`act`, `serve`, `microphone`, `whisper`, `press-menu` …) fails here, so the change is
  /// reviewed with this list.
  private static let readingSubcommands: Set<String> = ["permissions"]

  func testEveryCommandOnlyReads() {
    for command in DeskCommand.allCases {
      let subcommand = command.arguments.first ?? ""
      XCTAssertTrue(Self.readingSubcommands.contains(subcommand), "\(command) starts desk \(subcommand)")
    }
  }

  func testTheCommandsAreExactlyThese() {
    XCTAssertEqual(DeskCommand.allCases.map(\.arguments), [["permissions"], ["permissions", "--prompt"]])
  }

  func testDeskIsInTheApp() {
    XCTAssertTrue(FileManager.default.isExecutableFile(atPath: DeskProcess.executableURL.path))
  }

  /// Runs the desk in the app. On CI nothing is granted, so only the shape of the reply is checked.
  func testDeskReportsItsPermissions() async throws {
    _ = try await DeskProcess.permissions(asking: false)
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
      try DeskProcess.decodePermissions(reply),
      DeskPermissions(accessibility: true, screenRecording: false, inputMonitoring: true))
  }

  func testAnotherReplyIsRefused() {
    let reply = Data(#"{"type": "apps", "accessibility": true, "screen_recording": true, "input_monitoring": true}"#.utf8)
    XCTAssertThrowsError(try DeskProcess.decodePermissions(reply))
    XCTAssertThrowsError(try DeskProcess.decodePermissions(Data("not json".utf8)))
  }
}
