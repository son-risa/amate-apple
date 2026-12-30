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

/// AMATE Desk and its desk process carry no entitlement other than the App Group, and run with the
/// hardened runtime (RD-143). The built app's signature is checked by scripts/check-desk-app.py in
/// the release workflow; these read the files the signature comes from, because the Debug build
/// the unit tests run in has no hardened runtime.
final class DeskSigningTests: XCTestCase {
  private func repoFile(_ path: String) throws -> String {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
  }

  /// The AmateDesk target's section of project.yml, up to the next target.
  private func deskTarget() throws -> String {
    let project = try repoFile("project.yml")
    let start = try XCTUnwrap(project.range(of: "\n  AmateDesk:\n"))
    let rest = project[start.upperBound...]
    let end = rest.range(of: "\n  AmateDeskTests:\n")?.lowerBound ?? rest.endIndex
    return String(rest[..<end])
  }

  func testTheAppCarriesOnlyTheAppGroupEntitlement() throws {
    let target = try deskTarget()
    let keys = target.split(separator: "\n")
      .map { $0.trimmingCharacters(in: .whitespaces) }
      .filter { $0.hasPrefix("com.apple.") }
      .map { String($0.prefix { $0 != ":" }) }
    XCTAssertEqual(keys, ["com.apple.security.application-groups"])
  }

  func testTheAppRunsWithTheHardenedRuntime() throws {
    XCTAssertTrue(try deskTarget().contains("ENABLE_HARDENED_RUNTIME: YES"))
  }

  func testDeskIsSignedWithTheHardenedRuntimeAndNoEntitlements() throws {
    let script = try repoFile("scripts/embed-desk.sh")
    XCTAssertTrue(script.contains("--options runtime"))
    XCTAssertFalse(script.contains("--entitlements"))
  }
}
