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
    var fence: String?
    var i = 0
    while i < lines.count {
      let line = lines[i]
      if let open = fence {
        if line.hasPrefix(open) { fence = nil }
        i += 1
        continue
      }
      if line.hasPrefix("```") || line.hasPrefix("~~~") {
        fence = String(line.prefix(3))
        i += 1
        continue
      }
      guard i + 1 < lines.count, let header = row(line), let width = alignmentWidth(lines[i + 1]),
        width == header.count
      else {
        i += 1
        continue
      }
      var rows = [header]
      i += 2
      while i < lines.count, let cells = row(lines[i]) {
        rows.append(cells + Array(repeating: "", count: max(0, width - cells.count)))
        i += 1
      }
      tables.append(rows)
    }
    return tables
  }

  /// The cells of a line, or nil when it has no `|` other than an escaped one.
  private static func row(_ line: String) -> [String]? {
    var cells: [String] = []
    var cell = ""
    var pipes = 0
    var rest = Substring(line)
    while let c = rest.popFirst() {
      if c == "\\", rest.first == "|" {
        cell.append(rest.removeFirst())
      } else if c == "|" {
        cells.append(cell)
        cell = ""
        pipes += 1
      } else {
        cell.append(c)
      }
    }
    cells.append(cell)
    guard pipes > 0 else { return nil }
    if line.hasPrefix("|") { cells.removeFirst() }
    if line.hasSuffix("|") && !line.hasSuffix("\\|") { cells.removeLast() }
    return cells.map(clean)
  }

  /// The number of cells when the line is an alignment row such as `| :--- | :---: |`.
  private static func alignmentWidth(_ line: String) -> Int? {
    guard let cells = row(line), !cells.isEmpty,
      cells.allSatisfy({ $0.wholeMatch(of: #/:?-+:?/#) != nil })
    else { return nil }
    return cells.count
  }

  /// A tab or a line break (`<br>` in a cell) would start a new cell or row in the spreadsheet.
  private static func clean(_ cell: String) -> String {
    cell.replacing(#/<br\s*/?>/#.ignoresCase(), with: " ")
      .replacing("\t", with: " ")
      .trimmingCharacters(in: .whitespaces)
  }
}
