import AppKit

/// Answers the tool's calls in runs this Mac sent: checks each against the run table, writes the
/// journal's "before", asks AMATE Desk, writes the "after", and gives back what to return to the run.
@MainActor
final class DeskSteps {
  let link: DeskLinkClient
  private let journal: DeskJournal?
  private let mac: ThisMac
  private let runStep: @Sendable (DeskReadRequest) async -> DeskRunResult?
  /// The bundle IDs of the apps running now, for list.
  private let runningApps: @MainActor () -> [String]
  /// The run table's ages, on a clock the wall clock's changes do not move.
  private let clock: () -> ContinuousClock.Instant
  private var table = DeskRunTable()
  private var readers: [String: DeskCallReader] = [:]
  /// The latest tree of each app, by lowercased bundle ID, to name in the journal the element a step points at.
  private var trees: [String: String] = [:]

  /// Without a journal no step runs: its "before" could not be written.
  init(
    link: DeskLinkClient, journal: DeskJournal?,
    runStep: @escaping @Sendable (DeskReadRequest) async -> DeskRunResult? = {
      await DeskLinkClient.run($0, team: DeskLink.team, timeout: DeskTool.stepSeconds + 5)
    },
    clock: @escaping () -> ContinuousClock.Instant = { ContinuousClock.now },
    mac: ThisMac = .current,
    runningApps: @escaping @MainActor () -> [String] = {
      NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier)
    }
  ) {
    self.link = link
    self.journal = journal
    self.mac = mac
    self.runStep = runStep
    self.clock = clock
    self.runningApps = runningApps
  }

  /// The tool to send with a request, after asking AMATE Desk how it stands; nil when it should not go.
  func declaration() async -> [String: Any]? {
    guard let journal, !journal.isFull else { return nil }
    await link.refresh()
    return DeskTool.declaration(for: link.state, mac: mac.name)
  }

  /// The server took a request sent with the tool as this run.
  func sent(_ runID: String) {
    table.sent(runID, at: clock())
    readers[runID] = DeskCallReader()
  }

  /// Reads one event of a run's stream; returns the call it completes, if the run is one this Mac sent.
  func read(_ data: Data, in runID: String) -> DeskToolCall? {
    guard var reader = readers[runID] else { return nil }
    let call = reader.read(data)
    if reader.sawInsertedMessage { table.messageInserted(into: runID) }
    readers[runID] = reader
    return call
  }

  /// The signal body for a call, or nil when nothing should be sent: a tool that is not a page tool
  /// (the server runs those), or a call already answered.
  func answer(_ call: DeskToolCall, in runID: String) async -> [String: Any]? {
    guard call.name.hasPrefix("ui__") else { return nil }
    if let refusal = table.admit(call, in: runID, at: clock()) {
      return refusal == .repeatedCall ? nil : Self.body(call.callID, refused: refusal)
    }
    // AMATE Desk compares the deadline with its own wall clock, so it goes as a Date.
    guard let request = DeskTool.request(from: call.arguments, seenAt: Date()) else {
      return Self.body(call.callID, refused: .badArguments)
    }
    guard let journal else { return Self.body(call.callID, refused: .noJournal) }
    guard !journal.isFull else { return Self.body(call.callID, refused: .journalFull) }
    do {
      switch request {
      case .list:
        try journal.beforeList(runID: runID, callID: call.callID)
      case .read(let read):
        try journal.before(
          read, runID: runID, callID: call.callID,
          elementLine: read.element.flatMap { Self.elementLine($0, in: trees[read.app.lowercased()]) })
      }
    } catch DeskJournal.Failure.full {
      return Self.body(call.callID, refused: .journalFull)
    } catch {
      return Self.body(call.callID, refused: .unwritable)
    }
    let result: DeskRunResult
    switch request {
    case .list:
      result = await listRunning()
    case .read(let read):
      result = await runStep(read) ?? DeskRunResult(outcome: .failed, message: "AMATE Desk did not answer.")
      if let tree = result.tree { trees[read.app.lowercased()] = tree }
    }
    table.stepEnded(result.outcome, in: runID)
    do {
      try journal.after(result, runID: runID, callID: call.callID)
    } catch {
      table.stepEnded(.failed, in: runID)
      return Self.body(
        call.callID, result: DeskRunResult(outcome: .failed, message: "The step could not be recorded on this Mac."))
    }
    return Self.body(call.callID, result: result)
  }

  /// The list is read only while AMATE Desk is ready and not paused, as for the other steps; the apps
  /// are the ones listed in AMATE Desk as it answers now, not as it was when the tool was sent.
  private func listRunning() async -> DeskRunResult {
    await link.refresh()
    guard case .ready(let status) = link.state, !status.paused, !status.pauseNotSaved else {
      return .refused("AMATE Desk is not ready or is paused, so the running apps were not read. Ask the person.")
    }
    return DeskTool.running(status.listedApps, among: runningApps())
  }

  static func body(_ callID: String, refused refusal: DeskRunTable.Refusal) -> [String: Any] {
    body(callID, result: .refused(refusal.message))
  }

  /// `POST api/runs/<id>/signal` with the step's result. A picture goes as a JPEG.
  static func body(_ callID: String, result: DeskRunResult) -> [String: Any] {
    var answer: [String: Any] = [:]
    if result.outcome == .done {
      let parts = [result.appName, result.tree, result.message.isEmpty ? nil : result.message].compactMap { $0 }
      answer["content"] = parts.isEmpty ? "[empty result]" : parts.joined(separator: "\n")
      if let png = result.screenshotPNG, let jpeg = try? ImageShrink.jpeg(from: png) {
        answer["images"] = [["data": jpeg.base64EncodedString(), "mimeType": "image/jpeg"]]
      }
    } else {
      answer["content"] = result.message.isEmpty ? result.outcome.rawValue : result.message
      answer["isError"] = true
      answer["structured"] = ["outcome": result.outcome.rawValue]
    }
    return ["kind": "client_result", "callId": callID, "result": answer]
  }

  /// What the journal keeps of an element: from its line in the look before, the role (with subrole)
  /// and the first quoted text, which is its name. desk's line goes on with the description, value,
  /// placeholder and URL (`[id] Role:Subrole "name" (description) = "value" placeholder "…" url "…"`,
  /// upstream/qm-desk/PROTOCOL.md), and none of those is kept. A heading or list item keeps its mark only,
  /// since its text and the rest of the line cannot be told apart. An id on two lines gives nothing, as
  /// in AMATE Desk's ReadPlan.elements: rich text after `markdown:` can hold a line that starts with
  /// another element's id, and which line desk means is not known.
  static func elementLine(_ id: Int, in tree: String?) -> String? {
    guard let tree else { return nil }
    let mark = "[\(id)] "
    let lines = tree.split(separator: "\n").map { $0.drop { $0 == " " } }.filter { $0.hasPrefix(mark) }
    guard lines.count == 1, let line = lines.first else { return nil }
    let text = line.dropFirst(mark.count)
    let role = text.prefix { $0 != " " }
    if role == "-" || (!role.isEmpty && role.allSatisfy { $0 == "#" }) { return String(role) }
    guard !role.isEmpty, role.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == ":") }) else { return nil }
    let rest = text.dropFirst(role.count)
    guard rest.hasPrefix(" \""), let close = rest.dropFirst(2).firstIndex(of: "\"") else { return String(role) }
    return "\(role) \"\(rest.dropFirst(2)[..<close].prefix(80))\""
  }
}
