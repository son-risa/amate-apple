import Foundation

/// The runs this Mac sent with the tool, and the rules a call must pass before AMATE Desk is asked.
/// Only what this Mac can see for itself counts: whether it sent the run, how old the run is, what
/// happened to earlier calls in it, and what the stream showed.
struct DeskRunTable {
  enum Refusal: Error, Equatable {
    /// Another device's run, or one sent without the tool.
    case notSentHere
    case expired
    /// An earlier call in the run timed out, was stopped or failed; a retry of the run keeps its id.
    case endedBefore
    case repeatedCall
    /// Someone inserted a message into the run while it ran.
    case messageInserted
    case wrongTool
    case badArguments
    case journalFull
    case noJournal
    case unwritable

    var message: String {
      switch self {
      case .notSentHere: "This Mac did not send this request with the tool, so it does not run it."
      case .expired: "This request is too old for the tool. Ask the person to send it again."
      case .endedBefore:
        "An earlier step in this request was stopped, timed out or failed, so no more steps run. Ask the person what to do."
      case .repeatedCall: "This call has already been run."
      case .messageInserted:
        "A message was added to this request while it ran, so the tool no longer runs here. Ask the person to send a new request."
      case .wrongTool: "This Mac does not know that tool."
      case .badArguments: "The step does not fit the tool's schema."
      case .journalFull: "This Mac's record of steps is full, so no more steps run until it is sent."
      case .noJournal: "This Mac could not open its record of steps, so no steps run here."
      case .unwritable: "This Mac could not write its record of steps, so the step did not run."
      }
    }
  }

  static let lifetime: Duration = .seconds(5 * 60)

  private struct Run {
    var sent: ContinuousClock.Instant
    var endedBefore = false
    var messageInserted = false
    var calls: Set<String> = []
  }

  private var runs: [String: Run] = [:]

  mutating func sent(_ runID: String, at instant: ContinuousClock.Instant) {
    runs[runID] = Run(sent: instant)
    runs = runs.filter { instant - $0.value.sent <= Self.lifetime }
  }

  mutating func messageInserted(into runID: String) {
    runs[runID]?.messageInserted = true
  }

  /// A step came back other than done or refused.
  mutating func stepEnded(_ outcome: DeskRunResult.Outcome, in runID: String) {
    if outcome == .timedOut || outcome == .stopped || outcome == .failed { runs[runID]?.endedBefore = true }
  }

  /// Checks a call; when it passes, the call id is taken, so the same call never runs twice.
  mutating func admit(_ call: DeskToolCall, in runID: String, at instant: ContinuousClock.Instant) -> Refusal? {
    guard var run = runs[runID] else { return .notSentHere }
    guard instant - run.sent <= Self.lifetime else { return .expired }
    guard !run.calls.contains(call.callID) else { return .repeatedCall }
    run.calls.insert(call.callID)
    runs[runID] = run
    guard !run.messageInserted else { return .messageInserted }
    guard !run.endedBefore else { return .endedBefore }
    guard call.name == DeskTool.name else { return .wrongTool }
    return nil
  }
}
