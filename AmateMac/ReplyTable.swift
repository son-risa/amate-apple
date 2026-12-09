import Foundation

/// The Markdown tables in a reply, as tab-separated text that a spreadsheet splits into cells when
/// it is pasted.
enum ReplyTable {
  /// One line per row with a tab between cells, and an empty line between tables; nil when the
  /// reply has no table. The alignment row, the text around the tables and tables inside code
  /// blocks are left out.
  static func tsv(_ markdown: String) -> String? {
    let tables = tables(in: markdown)
    guard !tables.isEmpty else { return nil }
    return tables.map { $0.map { $0.joined(separator: "\t") }.joined(separator: "\n") }.joined(separator: "\n\n")
  }

  /// A table starts with a row followed by an alignment row with as many cells, as in GitHub's
  /// Markdown, and ends at the first line without a `|`. A row shorter than the first is filled
  /// with empty cells; a longer one keeps its extra cells, which the reply shows as text.
  static func tables(in markdown: String) -> [[[String]]] {
    let lines = markdown.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
      .map { $0.trimmingCharacters(in: .whitespaces) }
    var tables: [[[String]]] = []
    var open: Fence?
    var i = 0
    while i < lines.count {
      let line = lines[i]
      if let fence = open {
        if fence.isClosed(by: line) { open = nil }
        i += 1
        continue
      }
      if let fence = Fence(line) {
        open = fence
        i += 1
        continue
      }
      guard i + 1 < lines.count, let header = row(line), let width = alignmentWidth(lines[i + 1]),
        width == header.count
      else {
        i += 1
        continue
      }
      var rows = [header.map(cell)]
      i += 2
      while i < lines.count, let cells = row(lines[i]) {
        rows.append(cells.map(cell) + Array(repeating: "", count: max(0, width - cells.count)))
        i += 1
      }
      tables.append(rows)
    }
    return tables
  }

  /// The opening of a code block: three or more backticks or tildes. Only a line of the same mark,
  /// at least as long and with nothing after it, closes it.
  private struct Fence {
    let mark: Character
    let count: Int

    init?(_ line: String) {
      guard let mark = line.first, mark == "`" || mark == "~" else { return nil }
      count = line.prefix { $0 == mark }.count
      self.mark = mark
      guard count >= 3 else { return nil }
    }

    func isClosed(by line: String) -> Bool {
      line.count >= count && line.allSatisfy { $0 == mark }
    }
  }

  /// The cells of a line as written, or nil when it has no unescaped `|`. As in GitHub's
  /// Markdown, `\|` is a `|` in the cell and other escapes are left to the inline Markdown, so a
  /// `|` after `\\` ends the cell.
  private static func row(_ line: String) -> [String]? {
    var cells: [String] = []
    var cell = ""
    var pipes = 0
    var endsWithPipe = false
    var rest = Substring(line)
    while let c = rest.popFirst() {
      endsWithPipe = false
      if c == "\\", let next = rest.popFirst() {
        if next != "|" { cell.append(c) }
        cell.append(next)
      } else if c == "|" {
        cells.append(cell)
        cell = ""
        pipes += 1
        endsWithPipe = true
      } else {
        cell.append(c)
      }
    }
    cells.append(cell)
    guard pipes > 0 else { return nil }
    if line.hasPrefix("|") { cells.removeFirst() }
    if endsWithPipe { cells.removeLast() }
    return cells.map { $0.trimmingCharacters(in: .whitespaces) }
  }

  /// The number of cells when the line is an alignment row such as `| :--- | :---: |`.
  private static func alignmentWidth(_ line: String) -> Int? {
    guard let cells = row(line), !cells.isEmpty,
      cells.allSatisfy({ $0.wholeMatch(of: #/:?-+:?/#) != nil })
    else { return nil }
    return cells.count
  }

  /// The cell's text as the reply shows it, without the Markdown marks. A tab or a line break
  /// (`<br>`) would start a new cell or row in the spreadsheet, so it becomes a space.
  private static func cell(_ written: String) -> String {
    let flat = written.replacing(#/<br\s*/?>/#.ignoresCase(), with: " ").replacing("\t", with: " ")
    let shown =
      (try? AttributedString(markdown: flat, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
      .map { String($0.characters) } ?? flat
    return asText(shown.trimmingCharacters(in: .whitespaces))
  }

  /// A spreadsheet takes a cell starting with `=` or `@`, or with `+` or `-` before anything but a
  /// number, as a formula. The reply can carry text from other apps, so such a cell gets a
  /// leading `'`, which keeps it text.
  static func asText(_ cell: String) -> String {
    guard let first = cell.first, cell.count > 1 else { return cell }
    switch first {
    case "=", "@":
      return "'" + cell
    case "+", "-":
      var number = String(cell.dropFirst()).replacingOccurrences(of: ",", with: "")
      if number.hasSuffix("%") { number.removeLast() }
      return Double(number) == nil ? "'" + cell : cell
    default:
      return cell
    }
  }
}
