import Foundation

/// Turns a `DeskReadRequest` into one line for `desk serve`, or refuses it. The line is built from the
/// request's typed fields; nothing the assistant wrote reaches desk as it was written.
enum ReadPlan {
  enum Refusal: Error, Equatable {
    case paused
    case locked
    case notListed
    case appMoved
    case missingField
    case notReadable(role: String)
    case unknownElement
    case pastDeadline

    var message: String {
      switch self {
      case .paused: "AMATE Desk is paused. The person can resume it in AMATE Desk."
      case .locked: "The screen is locked."
      case .notListed: "The person has not let AMATE read this app. Ask them to add it in AMATE Desk."
      case .appMoved: "The app is no longer where it was when it was listed. Ask the person to choose it again in AMATE Desk."
      case .missingField: "The step lacks a field it needs."
      case .notReadable(let role):
        "Only rows, cells, tabs and disclosure triangles can be chosen; element is \(role)."
      case .unknownElement: "That element is not in the latest look at this app. Look again first."
      case .pastDeadline: "The time for this step has passed."
      }
    }
  }

  /// Roles `choose` may click, as desk writes them (the AX prefix dropped). Tabs are radio buttons
  /// with the tab subrole; buttons, links, menu items and text fields are never chosen.
  static func mayChoose(role: String, subrole: String?) -> Bool {
    switch role {
    case "Row", "Cell", "DisclosureTriangle": true
    case "RadioButton": subrole == "TabButton"
    default: false
    }
  }

  struct Element: Equatable, Sendable {
    var role: String
    var subrole: String?
  }

  /// Reads `[id] Role:Subrole …` from each line of a whole tree (desk is always asked for whole trees).
  /// Headings (`[id] ## …`), list items (`[id] - …`) and notes are kept with no role, so they cannot be chosen.
  static func elements(in tree: String) -> [Int: Element] {
    var found: [Int: Element] = [:]
    for line in tree.split(separator: "\n") {
      let text = line.drop { $0 == " " }
      guard text.first == "[", let close = text.firstIndex(of: "]"), let id = Int(text[text.index(after: text.startIndex)..<close])
      else { continue }
      let rest = text[text.index(after: close)...].drop { $0 == " " }
      let word = rest.prefix { !$0.isWhitespace && $0 != "\"" && $0 != "(" }
      let parts = word.split(separator: ":", maxSplits: 1).map(String.init)
      guard let role = parts.first, role.first?.isLetter == true else {
        found[id] = Element(role: "", subrole: nil)
        continue
      }
      found[id] = Element(role: role, subrole: parts.count > 1 ? parts[1] : nil)
    }
    return found
  }

  struct Context {
    var settings: DeskSettings
    var isLocked: Bool
    var now: Date
    /// From the latest look at this app; empty before the first.
    var elements: [Int: Element]
    var fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
  }

  /// The checks, in order, then desk's command. `id` is the serve request's id.
  static func line(for request: DeskReadRequest, id: UInt64, in context: Context) -> Result<String, Refusal> {
    guard !context.settings.paused else { return .failure(.paused) }
    guard !context.isLocked else { return .failure(.locked) }
    guard request.deadline > context.now else { return .failure(.pastDeadline) }
    guard let entry = context.settings.apps.entry(for: request.app) else { return .failure(.notListed) }
    guard context.fileExists(entry.path) else { return .failure(.appMoved) }
    let screenshot = request.screenshot ?? false
    let command: Command
    switch request.step {
    case .look:
      command = .observe(app: entry.path, screenshot: screenshot)
    case .scroll:
      guard let direction = request.direction else { return .failure(.missingField) }
      if let element = request.element, context.elements[element] == nil { return .failure(.unknownElement) }
      command = .act(
        app: entry.path, action: .scroll(element: request.element, direction: direction), screenshot: screenshot)
    case .choose:
      guard let element = request.element else { return .failure(.missingField) }
      guard let found = context.elements[element] else { return .failure(.unknownElement) }
      guard mayChoose(role: found.role, subrole: found.subrole) else {
        return .failure(.notReadable(role: found.subrole.map { "\(found.role):\($0)" } ?? found.role))
      }
      command = .act(app: entry.path, action: .click(element: element), screenshot: screenshot)
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard let data = try? encoder.encode(Line(id: id, cmd: command)), let text = String(data: data, encoding: .utf8)
    else { return .failure(.missingField) }
    return .success(text)
  }

  private struct Line: Encodable {
    var id: UInt64
    var cmd: Command
  }

  /// The only commands AMATE Desk sends to `desk serve`. Every tree is whole (`diff: false`), so the
  /// roles above always come from a complete look.
  enum Command: Encodable, Equatable {
    case observe(app: String, screenshot: Bool)
    case act(app: String, action: Action, screenshot: Bool)

    private enum Keys: String, CodingKey {
      case type, app, screenshot, diff, tree, actions, observe
    }

    func encode(to encoder: any Encoder) throws {
      var container = encoder.container(keyedBy: Keys.self)
      switch self {
      case .observe(let app, let screenshot):
        try container.encode("observe", forKey: .type)
        try container.encode(app, forKey: .app)
        try container.encode(screenshot, forKey: .screenshot)
        try container.encode(true, forKey: .tree)
      case .act(let app, let action, let screenshot):
        try container.encode("act", forKey: .type)
        try container.encode(app, forKey: .app)
        try container.encode([action], forKey: .actions)
        try container.encode(true, forKey: .observe)
        try container.encode(screenshot, forKey: .screenshot)
      }
      try container.encode(false, forKey: .diff)
    }
  }

  enum Action: Encodable, Equatable {
    case scroll(element: Int?, direction: DeskReadRequest.Direction)
    case click(element: Int)

    private enum Keys: String, CodingKey {
      case type, target, direction, index
    }

    func encode(to encoder: any Encoder) throws {
      var container = encoder.container(keyedBy: Keys.self)
      switch self {
      case .scroll(let element, let direction):
        try container.encode("scroll", forKey: .type)
        try container.encode(direction, forKey: .direction)
        if let element {
          var target = container.nestedContainer(keyedBy: Keys.self, forKey: .target)
          try target.encode(element, forKey: .index)
        }
      case .click(let element):
        try container.encode("click", forKey: .type)
        var target = container.nestedContainer(keyedBy: Keys.self, forKey: .target)
        try target.encode(element, forKey: .index)
      }
    }
  }
}
