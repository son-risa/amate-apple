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
      case .holdsControl: "That row or cell holds a button, a field or another control, or not all of it was shown, so it cannot be chosen."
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

  /// What a row or cell may hold and still be chosen. desk selects a row or cell by clicking a point on
  /// it, and that point may land on anything inside it, so everything else inside (a toggle, a level
  /// indicator, a colour well and roles not named here) keeps it from being chosen. An image that can
  /// be pressed shows no mark in the tree (desk leaves out the plain press action), so it cannot be told
  /// from a picture and is let through. A disclosure triangle opens or closes the row it sits in, as a
  /// choice of the row would. One string, because scripts/check-strings.py counts every literal as a key
  /// and some of these names are upstream keys.
  ///
  /// What the tree cannot show, so the rules here cannot see:
  /// - a group or a piece of text that takes only the plain press (desk leaves that action out), which
  ///   is let through like a picture;
  /// - parts deeper than desk's 200 levels, which desk drops without a note (deeper than `deepestIndent`
  ///   is refused anyway);
  /// - a row wider than the window: desk's `… offscreen` note in it keeps it from being chosen;
  /// - iPad apps, which run from a wrapper and are refused as `appMoved`.
  static let harmless = Set(
    "StaticText Image Group Row Cell Column Heading DisclosureTriangle".split(separator: " ").map(String.init)
  )
  .union([""])

  /// Containers `scroll` may be pointed at. Parts whose value changes when scrolled (a slider, a pop-up
  /// button, an incrementor) are not among them.
  static let scrollable: Set<String> = [
    "ScrollArea", "List", "Table", "Outline", "WebArea", "TextArea", "Group", "Browser",
  ]

  struct Element: Equatable, Sendable {
    var role: String
    var subrole: String?
    /// A row or cell with something inside it that a click might work, or with part of its inside left out.
    var holdsControl = false
    var insideWebArea = false
  }

  /// desk indents two spaces per level up to this depth; deeper lines stay at it, so nesting there cannot be read.
  static let deepestIndent = 50

  /// Reads `[id] Role:Subrole …` from each line of a whole tree (desk is always asked for whole trees),
  /// with what sits inside each row or cell. Headings (`[id] ## …`), list items (`[id] - …`) and notes are
  /// kept with no role, so they cannot be chosen. An id on two lines is kept with no role, so it cannot be
  /// chosen or scrolled either: rich text after `markdown:` runs on over lines of its own and writes a link
  /// as `[label](<url>)`, so a line there can start with another element's id, and which line desk means
  /// is not known.
  static func elements(in tree: String) -> [Int: Element] {
    var found: [Int: Element] = [:]
    var repeated: Set<Int> = []
    var open: [(indent: Int, id: Int)] = []
    func holdOpenRowsAndCells() {
      for outer in open where found[outer.id].map({ ["Row", "Cell"].contains($0.role) }) == true {
        found[outer.id]?.holdsControl = true
      }
    }
    for line in tree.split(separator: "\n") {
      let text = line.drop { $0 == " " }
      let indent = (line.count - text.count) / 2
      // A note in place of what was left out (`… 3 more not shown`, `… nothing readable inside`): the rows
      // and cells around it may hold anything.
      if text.first == "…" {
        while let last = open.last, last.indent >= indent { open.removeLast() }
        holdOpenRowsAndCells()
        continue
      }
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
      if !harmless.contains(element.role) || takesValue(rest) || hasOtherActions(rest) { holdOpenRowsAndCells() }
      // A row or cell that itself takes a value is edited, not only selected, by a click on it.
      if ["Row", "Cell"].contains(element.role) && takesValue(rest) { element.holdsControl = true }
      if indent >= deepestIndent { element.holdsControl = true }
      found[id] = element
      open.append((indent, id))
    }
    for id in repeated { found[id] = Element(role: "", subrole: nil) }
    return found
  }

  /// desk marks a part that takes a value with `settable` among the states in `[…]`.
  private static func takesValue(_ line: Substring) -> Bool {
    line.range(of: #"\[[^\]]*\bsettable\b[^\]]*\]"#, options: .regularExpression) != nil
  }

  /// desk writes actions other than a plain press as `<…>`. An app's own actions are written as the app
  /// names them (`<Name:Archive…>`), so only the first character after `<` is looked at.
  private static func hasOtherActions(_ line: Substring) -> Bool {
    line.range(of: #" <[^\s>]"#, options: .regularExpression) != nil
  }

  struct Context {
    var settings: DeskSettings
    var isLocked: Bool
    var now: Date
    /// From the latest look at this app; empty before the first.
    var elements: [Int: Element]
    /// The bundle ID of the app at a path, nil when nothing is there.
    var bundleID: (String) -> String? = ReadPlan.bundleID(at:)
    /// Whether the app with this bundle ID at this path is open. desk would open one that is not.
    var isRunning: (String, String) -> Bool = ReadPlan.isRunning(bundleID:at:)
  }

  /// Read from the Info.plist each time: `Bundle(path:)` keeps what it first read at a path, so an app
  /// swapped in there later would pass as the one listed.
  static func bundleID(at path: String) -> String? {
    let plist = URL(fileURLWithPath: path).appending(path: "Contents/Info.plist")
    return NSDictionary(contentsOf: plist)?["CFBundleIdentifier"] as? String
  }

  /// desk finds the app by its path and opens it if nothing is running from there, so a copy with the
  /// same bundle ID running from elsewhere does not count.
  static func isRunning(bundleID: String, at path: String) -> Bool {
    guard let wanted = realPath(path) else { return false }
    return NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains {
      $0.bundleURL.flatMap { realPath($0.path) } == wanted
    }
  }

  private static func realPath(_ path: String) -> String? {
    guard let resolved = realpath(path, nil) else { return nil }
    defer { free(resolved) }
    return String(cString: resolved)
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
    guard context.isRunning(found, entry.path) else { return .failure(.notRunning) }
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
