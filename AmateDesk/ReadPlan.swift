import AppKit

/// Turns a `DeskReadRequest` into one line for `desk serve`, or refuses it. The line is built from the
/// request's typed fields; nothing the assistant wrote reaches desk as it was written.
enum ReadPlan {
  enum Refusal: Error, Equatable {
    case paused
    case locked
    case notListed
    case appMoved
    case missingField
    case notRunning
    case notReadable(role: String)
    case holdsControl
    case insideWebPage
    case notScrollable(role: String)
    case noScrollTarget
    case unknownElement
    case pastDeadline

    var message: String {
      switch self {
      case .paused: "AMATE Desk is paused. The person can resume it in AMATE Desk."
      case .locked: "The screen is locked."
      case .notListed: "The person has not let AMATE read this app. Ask them to add it in AMATE Desk."
      case .appMoved: "The app is no longer where it was when it was listed. Ask the person to choose it again in AMATE Desk."
      case .missingField: "The step lacks a field it needs."
      case .notRunning: "The app is not open. Ask the person to open it; AMATE Desk does not open apps."
      case .notReadable(let role):
        "Only rows, cells, tabs and disclosure triangles can be chosen; element is \(role)."
      case .holdsControl: "That row or cell holds a button, a field or another control, so it cannot be chosen."
      case .insideWebPage: "Rows and cells inside a web page cannot be chosen."
      case .notScrollable(let role):
        "Only lists, tables, outlines, scroll areas, web areas, text areas and groups can be scrolled; element is \(role)."
      case .noScrollTarget: "Name the list, table or other area to scroll; the whole window is not scrolled."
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

  /// What a click on a row or cell might set off. desk selects a row or cell by clicking a point on it,
  /// and that point may land on anything inside it. One string, because scripts/check-strings.py
  /// counts every literal as a key and some of these names are upstream keys.
  static let controls = Set(
    "Button CheckBox Link PopUpButton MenuButton Switch Slider Incrementor ComboBox TextField TextArea RadioButton"
      .split(separator: " ").map(String.init))

  /// Containers `scroll` may be pointed at. Parts whose value changes when scrolled (a slider, a pop-up
  /// button, an incrementor) are not among them.
  static let scrollable: Set<String> = [
    "ScrollArea", "List", "Table", "Outline", "WebArea", "TextArea", "Group", "Browser",
  ]

  struct Element: Equatable, Sendable {
    var role: String
    var subrole: String?
    /// A row or cell with a control somewhere inside it.
    var holdsControl = false
    var insideWebArea = false
  }

  /// desk indents two spaces per level up to this depth; deeper lines stay at it, so nesting there cannot be read.
  static let deepestIndent = 50

  /// Reads `[id] Role:Subrole …` from each line of a whole tree (desk is always asked for whole trees),
  /// with what sits inside each row or cell. Headings (`[id] ## …`), list items (`[id] - …`) and notes are
  /// kept with no role, so they cannot be chosen. An id on two lines (rich text writes links as
  /// `[label](<url>)`, and a value can hold lines of its own) is kept with no role, so it cannot be chosen
  /// or scrolled either: which line desk means is not known.
  static func elements(in tree: String) -> [Int: Element] {
    var found: [Int: Element] = [:]
    var repeated: Set<Int> = []
    var open: [(indent: Int, id: Int)] = []
    for line in tree.split(separator: "\n") {
      let text = line.drop { $0 == " " }
      let indent = (line.count - text.count) / 2
      guard text.first == "[", let close = text.firstIndex(of: "]"), let id = Int(text[text.index(after: text.startIndex)..<close])
      else { continue }
      if found[id] != nil { repeated.insert(id) }
      while let last = open.last, last.indent >= indent { open.removeLast() }
      let rest = text[text.index(after: close)...].drop { $0 == " " }
      let word = rest.prefix { !$0.isWhitespace && $0 != "\"" && $0 != "(" }
      let parts = word.split(separator: ":", maxSplits: 1).map(String.init)
      var element = Element(role: "", subrole: nil)
      if let role = parts.first, role.first?.isLetter == true {
        element = Element(role: role, subrole: parts.count > 1 ? parts[1] : nil)
      }
      element.insideWebArea = open.contains { found[$0.id]?.role == "WebArea" }
      if controls.contains(element.role) {
        for outer in open where found[outer.id].map({ ["Row", "Cell"].contains($0.role) }) == true {
          found[outer.id]?.holdsControl = true
        }
      }
      if indent >= deepestIndent { element.holdsControl = true }
      found[id] = element
      open.append((indent, id))
    }
    for id in repeated { found[id] = Element(role: "", subrole: nil) }
    return found
  }

  struct Context {
    var settings: DeskSettings
    var isLocked: Bool
    var now: Date
    /// From the latest look at this app; empty before the first.
    var elements: [Int: Element]
    /// The bundle ID of the app at a path, nil when nothing is there.
    var bundleID: (String) -> String? = { Bundle(path: $0)?.bundleIdentifier }
    /// Whether an app with this bundle ID is open. desk would open one that is not.
    var isRunning: (String) -> Bool = { !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty }
  }

  /// The checks, in order, then desk's command. `id` is the serve request's id.
  static func line(for request: DeskReadRequest, id: UInt64, in context: Context) -> Result<String, Refusal> {
    guard !context.settings.paused else { return .failure(.paused) }
    guard !context.isLocked else { return .failure(.locked) }
    guard request.deadline > context.now else { return .failure(.pastDeadline) }
    guard let entry = context.settings.apps.entry(for: request.app) else { return .failure(.notListed) }
    guard let found = context.bundleID(entry.path), found.lowercased() == entry.bundleID.lowercased() else {
      return .failure(.appMoved)
    }
    guard context.isRunning(found) else { return .failure(.notRunning) }
    let screenshot = request.screenshot ?? false
    let command: Command
    switch request.step {
    case .look:
      command = .observe(app: entry.path, screenshot: screenshot)
    case .scroll:
      guard let direction = request.direction else { return .failure(.missingField) }
      // Without an element desk scrolls at the window's centre, which may be a slider or a pop-up button.
      guard let element = request.element else { return .failure(.noScrollTarget) }
      guard let found = context.elements[element] else { return .failure(.unknownElement) }
      guard scrollable.contains(found.role) else {
        return .failure(.notScrollable(role: found.subrole.map { "\(found.role):\($0)" } ?? found.role))
      }
      command = .act(app: entry.path, action: .scroll(element: element, direction: direction), screenshot: screenshot)
    case .choose:
      guard let element = request.element else { return .failure(.missingField) }
      guard let found = context.elements[element] else { return .failure(.unknownElement) }
      guard mayChoose(role: found.role, subrole: found.subrole) else {
        return .failure(.notReadable(role: found.subrole.map { "\(found.role):\($0)" } ?? found.role))
      }
      if ["Row", "Cell"].contains(found.role) {
        guard !found.insideWebArea else { return .failure(.insideWebPage) }
        guard !found.holdsControl else { return .failure(.holdsControl) }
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
    case scroll(element: Int, direction: DeskReadRequest.Direction)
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
        var target = container.nestedContainer(keyedBy: Keys.self, forKey: .target)
        try target.encode(element, forKey: .index)
      case .click(let element):
        try container.encode("click", forKey: .type)
        var target = container.nestedContainer(keyedBy: Keys.self, forKey: .target)
        try target.encode(element, forKey: .index)
      }
    }
  }
}
