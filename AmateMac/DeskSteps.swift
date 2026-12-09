import Foundation

/// Answers the tool's calls in runs this Mac sent: checks each against the run table, writes the
/// journal's "before", asks AMATE Desk, writes the "after", and gives back what to return to the run.
@MainActor
final class DeskSteps {
  let link: DeskLinkClient
  private let journal: DeskJournal?
  private let runStep: @Sendable (DeskReadRequest) async -> DeskRunResult?
  private let now: () -> Date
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
    now: @escaping () -> Date = Date.init
  ) {
    self.link = link
    self.journal = journal
    self.runStep = runStep
    self.now = now
  }

  /// The tool to send with a request, after asking AMATE Desk how it stands; nil when it should not go.
  func declaration() async -> [String: Any]? {
    guard let journal, !journal.isFull else { return nil }
    await link.refresh()
    return DeskTool.declaration(for: link.state)
  }

  /// The server took a request sent with the tool as this run.
  func sent(_ runID: String) {
    table.sent(runID, at: now())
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
    let seen = now()
    if let refusal = table.admit(call, in: runID, at: seen) {
      return refusal == .repeatedCall ? nil : Self.body(call.callID, refused: refusal)
    }
    guard let request = DeskTool.request(from: call.arguments, seenAt: seen) else {
      return Self.body(call.callID, refused: .badArguments)
    }
    guard let journal, !journal.isFull else { return Self.body(call.callID, refused: .journalFull) }
    let app = request.app.lowercased()
    do {
      try journal.before(
        request, runID: runID, callID: call.callID,
        elementLine: request.element.flatMap { Self.elementLine($0, in: trees[app]) })
    } catch {
      return Self.body(call.callID, refused: .journalFull)
    }
    let result =
      await runStep(request) ?? DeskRunResult(outcome: .failed, message: "AMATE Desk did not answer.")
    table.stepEnded(result.outcome, in: runID)
    if let tree = result.tree { trees[app] = tree }
    do {
      try journal.after(result, runID: runID, callID: call.callID)
    } catch {
      table.stepEnded(.failed, in: runID)
      return Self.body(
        call.callID, result: DeskRunResult(outcome: .failed, message: "The step could not be recorded on this Mac."))
    }
    return Self.body(call.callID, result: result)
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

  /// The element's own line from the look before, without its value: role, subrole and name only.
  static func elementLine(_ id: Int, in tree: String?) -> String? {
    guard let tree else { return nil }
    let mark = "[\(id)] "
    guard let line = tree.split(separator: "\n").lazy.map({ $0.drop { $0 == " " } }).first(where: { $0.hasPrefix(mark) })
    else { return nil }
    var text = String(line.dropFirst(mark.count))
    if let value = text.range(of: " = ") { text = String(text[..<value.lowerBound]) }
    return String(text.prefix(120))
  }
}
