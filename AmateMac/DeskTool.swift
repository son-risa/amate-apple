import Foundation
import SystemConfiguration

/// How this Mac is named to the assistant and in the record of steps, in the way AMATE's Electron app
/// names a machine: by its computer name, and by an id made afresh for the window. AMATE for Mac has one
/// window (the quick request panel), made once each time the app starts, so the id is made then. It is
/// never saved and no list of Macs is kept: the id does not follow the Mac from one launch to the next.
struct ThisMac: Equatable, Sendable {
  var name: String
  var windowID: String

  static let current = ThisMac(name: computerName(), windowID: UUID().uuidString.lowercased())

  /// The computer name from Sharing, which the person can change and two Macs can share; the local
  /// host name when it cannot be read. Both are read from the system's store, not from DNS, which
  /// `ProcessInfo.hostName` may wait on while the main thread is held.
  static func computerName() -> String {
    let name = [SCDynamicStoreCopyComputerName(nil, nil) as String?, SCDynamicStoreCopyLocalHostName(nil) as String?]
      .compactMap { $0 }.first { !$0.isEmpty }
    return String((name ?? "Mac").prefix(63))
  }
}

/// The tool AMATE for Mac sends with a request when AMATE Desk is ready: it reads an app the person
/// listed in AMATE Desk, or says which of those apps are running. The server accepts tools whose names
/// start with `ui__`.
enum DeskTool {
  static let name = "ui__mac_desk_read"
  /// How long the server waits for the result.
  static let timeoutMs = 60_000
  /// AMATE Desk is told to finish by then, so the result reaches the server before it stops waiting.
  static let stepSeconds: TimeInterval = 45
  static let descriptionLimit = 2_000

  /// Nil unless AMATE Desk is ready, not paused, and has apps listed.
  static func declaration(for state: DeskLinkClient.State, mac: String = ThisMac.current.name) -> [String: Any]? {
    guard case .ready(let status) = state, !status.paused, !status.pauseNotSaved, !status.listedApps.isEmpty
    else { return nil }
    return [
      "name": name,
      "description": description(apps: status.listedApps, mac: mac),
      "inputSchema": inputSchema(apps: status.listedApps),
      "timeoutMs": timeoutMs,
    ]
  }

  static func description(apps: [DeskStatus.ListedApp], mac: String = ThisMac.current.name) -> String {
    let intro = """
      Reads an app on the person's Mac named "\(quotable(mac))", through AMATE Desk. It only reads. To know which \
      apps are running on the Mac, use step list: it needs no app and returns which of the apps below \
      are running now. look returns the front window's elements as a tree of [id] lines (and a picture \
      when screenshot is true); scroll scrolls a list, table or other area by its id; choose selects a \
      row, cell, tab or disclosure triangle by its id. look, scroll and choose need app. Look before \
      scroll or choose; ids come from the latest look. It cannot type, press buttons or open apps. \
      The person can stop it at any time; if it was stopped, do not go on, ask them. Apps it may read:
      """
    var text = intro
    for app in apps {
      let line = "\n- \(app.name) (\(app.bundleID))"
      guard text.count + line.count <= descriptionLimit else { break }
      text += line
    }
    return text
  }

  /// The person names the Mac; a double quote or a line break in the name would end the quotation.
  static func quotable(_ name: String) -> String {
    var quoted = String.UnicodeScalarView()
    for scalar in name.unicodeScalars {
      quoted.append(scalar == "\"" ? "'" : CharacterSet.controlCharacters.contains(scalar) ? " " : scalar)
    }
    return String(quoted)
  }

  static func inputSchema(apps: [DeskStatus.ListedApp]) -> [String: Any] {
    [
      "type": "object",
      "properties": [
        "app": [
          "type": "string", "enum": apps.map(\.bundleID),
          "description": "The app's bundle ID, from the list. Needed by look, scroll and choose; not given with list.",
        ],
        "step": ["type": "string", "enum": ["list", "look", "scroll", "choose"]],
        "element": ["type": "integer", "description": "An id from the latest look. Needed by scroll and choose."],
        "direction": ["type": "string", "enum": ["up", "down", "left", "right"], "description": "Needed by scroll."],
        "screenshot": ["type": "boolean", "description": "Also return a picture of the window."],
      ] as [String: Any],
      "required": ["step"],
      "additionalProperties": false,
    ]
  }

  /// What a call asks for: a step AMATE Desk takes, or which listed apps are running, which AMATE
  /// answers itself.
  enum Request: Equatable {
    case read(DeskReadRequest)
    case list
  }

  /// The assistant's arguments as a step for AMATE Desk, with AMATE's own deadline, or as list. Nil
  /// when they do not fit the schema: an unknown field, a wrong type, a missing step, a read step
  /// without app, or list with anything beside it.
  static func request(from arguments: Data, seenAt: Date) -> Request? {
    struct Arguments: Decodable {
      var app: String?
      var step: String
      var element: Int?
      var direction: DeskReadRequest.Direction?
      var screenshot: Bool?
    }
    let known: Set<String> = ["app", "step", "element", "direction", "screenshot"]
    guard let object = try? JSONSerialization.jsonObject(with: arguments) as? [String: Any],
      Set(object.keys).isSubset(of: known),
      let decoded = try? JSONDecoder().decode(Arguments.self, from: arguments)
    else { return nil }
    if decoded.step == "list" { return object.keys.count == 1 ? .list : nil }
    guard let step = DeskReadRequest.Step(rawValue: decoded.step), let app = decoded.app else { return nil }
    return .read(
      DeskReadRequest(
        app: app, step: step, element: decoded.element, direction: decoded.direction,
        screenshot: decoded.screenshot, deadline: seenAt.addingTimeInterval(stepSeconds)))
  }

  /// The listed apps among those running, in the list's order. Only the listed name and bundle ID go
  /// back; an app that is running but not listed is not named.
  static func running(_ listed: [DeskStatus.ListedApp], among bundleIDs: [String]) -> DeskRunResult {
    let open = Set(bundleIDs.map { $0.lowercased() })
    let apps = listed.filter { open.contains($0.bundleID.lowercased()) }
    guard !apps.isEmpty else { return DeskRunResult(outcome: .done, message: "None of the listed apps is running.") }
    let lines = apps.map { "- \($0.name) (\($0.bundleID))" }
    return DeskRunResult(outcome: .done, message: (["Listed apps running now:"] + lines).joined(separator: "\n"))
  }
}

/// A call of the tool, read from a run's event stream.
struct DeskToolCall: Equatable, Sendable {
  var callID: String
  var name: String
  /// The arguments as JSON.
  var arguments: Data
}

/// Reads tool calls and inserted messages from one run's event stream (GET api/runs/<id>/events).
/// AMATE writes a call as one `TOOL_CALL_START` carrying `args`; the AG-UI form, where `TOOL_CALL_ARGS`
/// deltas follow until `TOOL_CALL_END`, is read too.
struct DeskCallReader {
  private var started: [String: (name: String, arguments: String)] = [:]
  /// Set once the run shows a message inserted while it ran.
  private(set) var sawInsertedMessage = false

  /// The call this event completes, if any.
  mutating func read(_ data: Data) -> DeskToolCall? {
    guard let event = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let type = event["type"] as? String
    else { return nil }
    switch type {
    case "TOOL_CALL_START":
      guard let id = event["toolCallId"] as? String, let name = event["toolCallName"] as? String else { return nil }
      guard let args = event["args"] else {
        started[id] = (name, "")
        return nil
      }
      return DeskToolCall(callID: id, name: name, arguments: Self.arguments(in: args))
    case "TOOL_CALL_ARGS":
      guard let id = event["toolCallId"] as? String, let delta = event["delta"] as? String else { return nil }
      started[id]?.arguments += delta
      return nil
    case "TOOL_CALL_END":
      guard let id = event["toolCallId"] as? String, let call = started.removeValue(forKey: id) else { return nil }
      return DeskToolCall(callID: id, name: call.name, arguments: Data(call.arguments.utf8))
    case "CUSTOM":
      if event["name"] as? String == "run", let value = event["value"] as? [String: Any],
        let activity = value["activity"], Self.holdsInsertedMessage(activity)
      {
        sawInsertedMessage = true
      }
      return nil
    default:
      return nil
    }
  }

  /// AMATE sends its call record without the tool's name, which is `toolCallName`: `{client, args}`,
  /// with `retrySafe` and `rerun` beside them on a retried call. The tool's own arguments are under `args`.
  private static func arguments(in args: Any) -> Data {
    if let text = args as? String { return Data(text.utf8) }
    var inner = args
    if let record = args as? [String: Any], record["client"] as? Bool == true, let nested = record["args"] { inner = nested }
    if let text = inner as? String { return Data(text.utf8) }
    return (try? JSONSerialization.data(withJSONObject: inner)) ?? Data()
  }

  /// The run's activity lists a `SteeringMessage` for a message inserted into it. Its exact shape is
  /// not known yet, so any string equal to that kind, at any depth, counts.
  private static func holdsInsertedMessage(_ value: Any) -> Bool {
    switch value {
    case let text as String: text == "SteeringMessage"
    case let list as [Any]: list.contains { holdsInsertedMessage($0) }
    case let object as [String: Any]: object.values.contains { holdsInsertedMessage($0) }
    default: false
    }
  }
}
