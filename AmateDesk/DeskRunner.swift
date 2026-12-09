import CoreGraphics
import Foundation

/// Runs AMATE's reading steps through one `desk serve`, one step at a time. desk keeps element ids
/// between looks only within one process, so the process stays up between steps until a step is
/// stopped or runs out of time.
actor DeskRunner {
  private let desk: URL
  private let settingsURL: URL
  private let isLocked: @Sendable () -> Bool
  private var session: DeskSession?
  private var nextID: UInt64 = 1
  /// From the latest look at each listed app, by lowercased bundle ID.
  private var elements: [String: [Int: ReadPlan.Element]] = [:]
  private var running = false
  private var ending: DeskRunResult.Outcome?

  init(
    desk: URL = DeskProcess.executableURL, settingsURL: URL = DeskSettings.defaultURL,
    isLocked: @escaping @Sendable () -> Bool = { DeskRunner.screenIsLocked() }
  ) {
    self.desk = desk
    self.settingsURL = settingsURL
    self.isLocked = isLocked
  }

  /// Without a login session's dictionary the screen counts as locked.
  static func screenIsLocked() -> Bool {
    guard let info = CGSessionCopyCurrentDictionary() as? [String: Any] else { return true }
    return info["CGSSessionScreenIsLocked"] as? Bool ?? false
  }

  func run(_ request: DeskReadRequest) async -> DeskRunResult {
    guard !running else { return .refused("Another step is still running.") }
    let key = request.app.lowercased()
    let id = nextID
    nextID += 1
    let context = ReadPlan.Context(
      settings: DeskSettings.load(from: settingsURL), isLocked: isLocked(), now: Date(), elements: elements[key] ?? [:])
    let line: String
    switch ReadPlan.line(for: request, id: id, in: context) {
    case .failure(let refusal): return .refused(refusal.message)
    case .success(let built): line = built
    }
    running = true
    ending = nil
    defer { running = false }
    let session: DeskSession
    do {
      session = try self.session ?? DeskSession(desk: desk)
    } catch {
      return DeskRunResult(outcome: .failed, message: "desk could not be started.")
    }
    self.session = session
    let timer = Task { [weak self] in
      try? await Task.sleep(for: .seconds(max(0, request.deadline.timeIntervalSinceNow)))
      guard !Task.isCancelled else { return }
      await self?.end(.timedOut)
    }
    defer { timer.cancel() }
    let data = await Task.detached { try? session.exchange(line) }.value
    if let ending {
      return DeskRunResult(
        outcome: ending,
        message: ending == .stopped
          ? "The person stopped AMATE Desk. Do not go on; ask them what to do."
          : "The step ran out of time and was stopped.")
    }
    guard let data, let reply = try? DeskReply.decode(data), reply.id == id else {
      end(.failed)
      return DeskRunResult(outcome: .failed, message: "desk gave no answer AMATE Desk could read.")
    }
    return take(reply, app: key)
  }

  /// Pauses AMATE Desk and ends the step that is running, if any.
  func stop() {
    var settings = DeskSettings.load(from: settingsURL)
    settings.paused = true
    try? settings.save(to: settingsURL)
    end(.stopped)
  }

  private func end(_ outcome: DeskRunResult.Outcome) {
    if running { ending = outcome }
    session?.terminate()
    session = nil
    elements = [:]
  }

  private func take(_ reply: DeskReply, app key: String) -> DeskRunResult {
    let observation = reply.observation
    if let observation {
      // desk matched the listed path; a different app answering means the path now holds another app.
      guard observation.bundleID?.lowercased() == key else {
        elements[key] = nil
        return DeskRunResult(outcome: .failed, message: "Another app answered at the listed place, so nothing is shown.")
      }
      elements[key] = ReadPlan.elements(in: observation.tree)
    }
    return DeskRunResult(
      outcome: reply.failure == nil ? .done : .failed, message: reply.failure?.message ?? "",
      appName: observation?.app, tree: observation?.tree,
      screenshotPNG: observation?.screenshot.flatMap { Data(base64Encoded: $0.pngBase64) })
  }
}

/// The parts of desk's reply AMATE Desk reads: an observation, an act with its observation, or an error.
struct DeskReply: Equatable {
  struct Observation: Decodable, Equatable {
    struct Screenshot: Decodable, Equatable {
      var pngBase64: String
    }

    var app: String
    var bundleID: String?
    var tree: String
    var screenshot: Screenshot?

    private enum CodingKeys: String, CodingKey {
      case app, bundleID = "bundleId", tree, screenshot
    }
  }

  struct Failure: Decodable, Equatable {
    var message: String
  }

  var id: UInt64
  var observation: Observation?
  var failure: Failure?

  static func decode(_ data: Data) throws -> DeskReply {
    struct Line: Decodable {
      var id: UInt64
      var reply: Body
    }
    struct Body: Decodable {
      var type: String
      var observation: Observation?
      var failure: Failure?
      var observationFailure: Failure?
      var message: String?
    }
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let line = try decoder.decode(Line.self, from: data)
    switch line.reply.type {
    case "observation":
      return DeskReply(id: line.id, observation: try decoder.decode(ObservationLine.self, from: data).reply)
    case "acted":
      return DeskReply(
        id: line.id, observation: line.reply.observation, failure: line.reply.failure ?? line.reply.observationFailure)
    case "error":
      return DeskReply(id: line.id, failure: Failure(message: line.reply.message ?? "desk failed."))
    default:
      throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "unexpected \(line.reply.type)"))
    }
  }

  private struct ObservationLine: Decodable {
    var reply: Observation
  }
}

/// One `desk serve` process: a line goes in, a line comes out.
final class DeskSession: @unchecked Sendable {
  private let process = Process()
  private let input = Pipe()
  private let output = Pipe()
  private var buffer = Data()

  init(desk: URL) throws {
    guard FileManager.default.isExecutableFile(atPath: desk.path) else { throw DeskFailure.missing }
    process.executableURL = desk
    process.arguments = DeskCommand.serve.arguments
    process.standardInput = input
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    try process.run()
  }

  /// Blocks until desk answers or the process ends.
  func exchange(_ line: String) throws -> Data {
    try input.fileHandleForWriting.write(contentsOf: Data((line + "\n").utf8))
    while true {
      if let newline = buffer.firstIndex(of: 0x0A) {
        let answer = buffer[buffer.startIndex..<newline]
        buffer = Data(buffer[buffer.index(after: newline)...])
        return Data(answer)
      }
      let more = output.fileHandleForReading.availableData
      guard !more.isEmpty else { throw DeskFailure.exited(process.isRunning ? 0 : process.terminationStatus) }
      buffer.append(more)
    }
  }

  /// desk lets go of held keys and buttons on SIGTERM; SIGKILL only if it has not ended 3 seconds later.
  func terminate() {
    guard process.isRunning else { return }
    process.terminate()
    DispatchQueue.global().asyncAfter(deadline: .now() + 3) { [self] in
      if process.isRunning { kill(process.processIdentifier, SIGKILL) }
    }
  }
}
