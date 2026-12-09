import Foundation

/// The parts of a run's event stream (GET api/runs/<id>/events) that a quick request shows.
struct RunEvent: Decodable {
  let type: String
  let name: String?
  let value: Value?

  struct Value: Decodable {
    let status: String?
    let partial: String?
    let partialStartOffset: Int?
    let result: Result?
    let offset: Int?
    let delta: String?
  }

  struct Result: Decodable {
    let status: String
    let reply: String?
    let reason: String?
    let stopped: Bool?
  }
}

/// Run and result statuses the reply looks at. Raw values come from the case names, so
/// scripts/check-strings.py does not read them as text shown to people.
enum RunStatus: String {
  case done
  case failed
  case refused
  case pendingApproval = "pending_approval"
}

/// The reply as the events build it. Offsets count UTF-16 units, as the server does.
struct RunReply: Equatable {
  enum End: Equatable {
    case replied
    case stopped
    case needsApproval
    case failed(String)
  }

  private(set) var text = ""
  private(set) var end: End?
  private var startOffset = 0

  private var endOffset: Int { startOffset + text.utf16.count }

  static func approvalNeeded() -> RunReply {
    var reply = RunReply()
    reply.end = .needsApproval
    return reply
  }

  /// Returns true once the run has ended.
  mutating func apply(_ event: RunEvent) -> Bool {
    if event.type == "RUN_FINISHED" {
      if end == nil { end = .replied }
      return true
    }
    guard let value = event.value else { return false }
    switch event.name {
    case "run":
      if let partial = value.partial {
        text = partial
        startOffset = value.partialStartOffset ?? 0
      }
      if let result = value.result {
        finish(result, partial: value.partial)
        return true
      }
      if value.status == RunStatus.failed.rawValue {
        end = .failed(String(localized: "AMATE could not finish this request."))
        return true
      }
      if value.status == RunStatus.done.rawValue {
        end = .replied
        return true
      }
      return false
    case "delta":
      guard let offset = value.offset, let delta = value.delta, offset >= startOffset, offset <= endOffset
      else { return false }
      let incoming = Array(delta.utf16)
      let overlap = endOffset - offset
      if overlap < incoming.count {
        text += String(decoding: incoming.dropFirst(overlap), as: UTF16.self)
      }
      return false
    default:
      return false
    }
  }

  mutating func finish(_ result: RunEvent.Result, partial: String?) {
    switch RunStatus(rawValue: result.status) {
    case .pendingApproval:
      end = .needsApproval
    case .failed, .refused:
      end = .failed(result.reason ?? String(localized: "AMATE could not finish this request."))
    default:
      if result.stopped == true {
        text = partial ?? text
        end = .stopped
      } else {
        text = result.reply ?? partial ?? text
        end = .replied
      }
    }
  }
}
