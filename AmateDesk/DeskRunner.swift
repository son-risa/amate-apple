import AppKit
import CoreGraphics

/// Runs AMATE's reading steps through one `desk serve`, one step at a time. desk keeps element ids
/// between looks only within one process, so the process stays up between steps until a step is
/// stopped or runs out of time.
actor DeskRunner {
  private let desk: URL
  private let settingsURL: URL
  private let isLocked: @Sendable () -> Bool
  private let bundleID: @Sendable (String) -> String?
  private let isRunning: @Sendable (String, String) -> Bool
  /// The longest a step may run, whatever deadline the request asks for.
  let longestStep: TimeInterval
  /// Told the listed app's name when a step starts, and nil when it ends, for the indicator.
  private let onActivity: @Sendable (String?) -> Void
  /// Told when a stop pauses AMATE Desk, whoever stopped it, so the menu can offer Resume.
  private let onPause: @Sendable () -> Void
  private var session: DeskSession?
  private var nextID: UInt64 = 1
  /// From the latest look at each listed app, by lowercased bundle ID.
  private var elements: [String: [Int: ReadPlan.Element]] = [:]
  /// The id of the step that is running, and the connection that sent it.
  private var current: (id: UInt64, sender: UUID)?
  private var ending: DeskRunResult.Outcome?
  /// Kept here as well as in the settings file, so a stop holds even when the file cannot be written.
  private(set) var paused = false
  private(set) var pauseNotSaved = false
  /// Counts stops, so a resume can tell that one came while it was writing.
  private var stops = 0
  private let writes = DispatchQueue(label: "jp.co.sonrisa.amate.desk.settings")
  /// Runs on the write queue before each write of the settings file. Tests hold a write here to fix
  /// the order of a stop and a resume.
  private let beforeWrite: @Sendable () -> Void

  init(
    desk: URL = DeskProcess.executableURL, settingsURL: URL = DeskSettings.defaultURL,
    isLocked: @escaping @Sendable () -> Bool = { DeskRunner.screenIsLocked() },
    bundleID: @escaping @Sendable (String) -> String? = { ReadPlan.bundleID(at: $0) },
    isRunning: @escaping @Sendable (String, String) -> Bool = { ReadPlan.isRunning(bundleID: $0, at: $1) },
    longestStep: TimeInterval = 30,
    onActivity: @escaping @Sendable (String?) -> Void = { _ in },
    onPause: @escaping @Sendable () -> Void = {},
    beforeWrite: @escaping @Sendable () -> Void = {}
  ) {
    // A write to a desk that has ended must fail, not end AMATE Desk.
    signal(SIGPIPE, SIG_IGN)
    self.desk = desk
    self.settingsURL = settingsURL
    self.isLocked = isLocked
    self.bundleID = bundleID
    self.isRunning = isRunning
    self.longestStep = longestStep
    self.onActivity = onActivity
    self.onPause = onPause
    self.beforeWrite = beforeWrite
  }

  /// AMATE's deadline, but never further off than `longest` seconds, whatever AMATE sent.
  static func deadline(for request: DeskReadRequest, now: Date, longest: TimeInterval) -> Date {
    min(request.deadline, now.addingTimeInterval(longest))
  }

  /// Without a login session's dictionary the screen counts as locked.
  static func screenIsLocked() -> Bool {
    guard let info = CGSessionCopyCurrentDictionary() as? [String: Any] else { return true }
    return info["CGSSessionScreenIsLocked"] as? Bool ?? false
  }

  /// `sender` names the connection the step came on; when it closes, the step stops.
  func run(_ request: DeskReadRequest, sender: UUID = UUID()) async -> DeskRunResult {
    guard current == nil else { return .refused("Another step is still running.") }
    if let session, !session.isRunning {
      // A desk that has ended forgot its element ids.
      self.session = nil
      elements = [:]
    }
    let key = request.app.lowercased()
    let id = nextID
    nextID += 1
    var settings = DeskSettings.load(from: settingsURL)
    settings.paused = settings.paused || paused
    // The lock is checked before the step only; a step already sent to desk runs on if the screen locks.
    let context = ReadPlan.Context(
      settings: settings, isLocked: isLocked(), now: Date(), elements: elements[key] ?? [:], bundleID: bundleID,
      isRunning: isRunning)
    let line: String
    switch ReadPlan.line(for: request, id: id, in: context) {
    case .failure(let refusal): return .refused(refusal.message)
    case .success(let built): line = built
    }
    current = (id, sender)
    ending = nil
    onActivity(context.settings.apps.entry(for: request.app)?.name ?? request.app)
    defer {
      current = nil
      onActivity(nil)
    }
    let session: DeskSession
    do {
      session = try self.session ?? DeskSession(desk: desk)
    } catch {
      return DeskRunResult(outcome: .failed, message: "desk could not be started.")
    }
    self.session = session
    let deadline = Self.deadline(for: request, now: Date(), longest: longestStep)
    let timer = Task { [weak self] in
      try? await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
      guard !Task.isCancelled else { return }
      await self?.end(.timedOut, step: id)
    }
    defer { timer.cancel() }
    let data = await Task.detached { try? session.exchange(line) }.value
    if let ending {
      return DeskRunResult(
        outcome: ending,
        message: ending == .stopped
          ? "AMATE Desk was stopped. Do not go on; ask the person what to do."
          : "The step ran out of time and was stopped.")
    }
    guard let data, let reply = try? DeskReply.decode(data), reply.id == id else {
      end(.failed, step: id)
      return DeskRunResult(outcome: .failed, message: "desk gave no answer AMATE Desk could read.")
    }
    return take(reply, app: key)
  }

  /// Pauses AMATE Desk and ends the step that is running, if any. The file is written last: another
  /// process holding its lock makes the write wait, and the step must have ended by then.
  func stop() async {
    paused = true
    stops += 1
    end(.stopped)
    onPause()
    do {
      _ = try await updateSettings { $0.paused = true }
      pauseNotSaved = false
    } catch {
      // A resume written after this stop may come back to the actor first and end the pause; the file
      // then says not paused, so nothing is held unsaved.
      pauseNotSaved = paused
    }
  }

  /// In the agent every change to the settings file goes through here, written one at a time in the
  /// order asked. The lock is waited for off the actor, so a stop is not held up behind it.
  func updateSettings(_ change: @escaping @Sendable (inout DeskSettings) -> Void) async throws -> DeskSettings {
    let url = settingsURL
    let writes = writes
    let beforeWrite = beforeWrite
    return try await withCheckedThrowingContinuation { continuation in
      writes.async {
        beforeWrite()
        continuation.resume(with: Result { try DeskSettings.update(at: url, change) })
      }
    }
  }

  /// Only AMATE Desk's own window or menu calls this. The file and the pause held here are cleared in
  /// one call, so a stop cannot land between the two and be lost. A stop that comes while the file is
  /// written is written after it, and the pause it holds here stays.
  @discardableResult
  func resume() async throws -> DeskSettings {
    let stopsBefore = stops
    let settings = try await updateSettings { $0.paused = false }
    if stops == stopsBefore {
      paused = false
      pauseNotSaved = false
    }
    return settings
  }

  /// AMATE closed the connection (it quit, crashed or gave up waiting): the step it sent stops.
  func senderGone(_ sender: UUID) {
    guard let current, current.sender == sender else { return }
    end(.stopped, step: current.id)
  }

  /// With `step`, only that step is ended, so a timer that fires late cannot end the next one.
  private func end(_ outcome: DeskRunResult.Outcome, step: UInt64? = nil) {
    if let step, current?.id != step { return }
    if current != nil { ending = outcome }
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

  var isRunning: Bool { process.isRunning }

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
