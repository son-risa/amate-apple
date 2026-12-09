import Foundation

/// The commands AMATE Desk may give desk (upstream/qm-desk). desk can also type, click, listen to
/// the microphone and transcribe; AMATE Desk starts it only with the arguments listed here, and
/// `DeskProcessTests` fails when a command outside the reading ones is added. desk's `--prompt` is
/// never passed: it would also ask for Input Monitoring, which AMATE Desk does not use.
/// AMATE Desk asks for its permissions itself (`DeskModel.askForPermissions`).
enum DeskCommand: CaseIterable, Sendable {
  /// Reports the permissions without asking for them.
  case permissions
  /// Takes one JSON line at a time. AMATE Desk writes only the lines `ReadPlan` builds: a look, or a
  /// scroll or a choice followed by a look.
  case serve

  var arguments: [String] {
    switch self {
    case .permissions: ["permissions"]
    case .serve: ["serve"]
    }
  }
}

enum DeskFailure: Error, Equatable {
  case missing
  case exited(Int32)
  case unreadable
}

enum DeskProcess {
  /// desk sits beside the app's own executable, so macOS gives it the app's permissions.
  static var executableURL: URL {
    Bundle.main.bundleURL.appending(path: "Contents/MacOS/desk")
  }

  static func output(of command: DeskCommand, desk: URL = executableURL) async throws -> Data {
    guard FileManager.default.isExecutableFile(atPath: desk.path) else { throw DeskFailure.missing }
    return try await Task.detached {
      let process = Process()
      process.executableURL = desk
      process.arguments = command.arguments
      let out = Pipe()
      process.standardOutput = out
      process.standardError = FileHandle.nullDevice
      try process.run()
      let data = out.fileHandleForReading.readDataToEndOfFile()
      process.waitUntilExit()
      guard process.terminationStatus == 0 else { throw DeskFailure.exited(process.terminationStatus) }
      return data
    }.value
  }

  static func permissions() async throws -> DeskPermissions {
    try decodePermissions(await output(of: .permissions))
  }

  /// desk prints `{"type": "permissions", "accessibility": …, "screen_recording": …, "input_monitoring": …, …}`.
  static func decodePermissions(_ data: Data) throws -> DeskPermissions {
    struct Reply: Decodable {
      var type: String
      var accessibility: Bool
      var screenRecording: Bool
    }
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    guard let reply = try? decoder.decode(Reply.self, from: data), reply.type == "permissions" else {
      throw DeskFailure.unreadable
    }
    return DeskPermissions(accessibility: reply.accessibility, screenRecording: reply.screenRecording)
  }
}
