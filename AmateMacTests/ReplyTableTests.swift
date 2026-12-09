import XCTest

@testable import Amate

/// A reply's Markdown tables become text a spreadsheet splits into cells when pasted.
final class ReplyTableTests: XCTestCase {
  func testAReplyWithoutATableHasNoTableToCopy() {
    XCTAssertNil(ReplyTable.tsv(""))
    XCTAssertNil(ReplyTable.tsv("Plain text, and a | that is not a table."))
    XCTAssertNil(ReplyTable.tsv("| Name | Price |\nnot an alignment row"))
    XCTAssertNil(ReplyTable.tsv("| a | b |\n| --- |\n| 1 | 2 |"))
  }

  func testOnlyTheTableIsCopiedWithoutTheTextAroundIt() {
    let reply = """
      Here are the prices:

      | Item | Price |
      | ---- | ----- |
      | Tea  | 450   |
      | Cake | 600   |

      Ask if you need more.
      """
    XCTAssertEqual(ReplyTable.tsv(reply), "Item\tPrice\nTea\t450\nCake\t600")
  }

  func testTheAlignmentRowIsLeftOut() {
    let reply = """
      |Left|Centre|Right|
      |:---|:---:|---:|
      |a|b|c|
      """
    XCTAssertEqual(ReplyTable.tsv(reply), "Left\tCentre\tRight\na\tb\tc")
  }

  func testRowsWithoutOuterPipesAreRead() {
    XCTAssertEqual(ReplyTable.tsv("Name | Team\n--- | ---\nAlice | Sales"), "Name\tTeam\nAlice\tSales")
  }

  func testTwoTablesAreCopiedWithAnEmptyLineBetween() {
    let reply = """
      April:

      | Day | Sales |
      |---|---|
      | 1 | 10 |

      May:

      | Day | Sales |
      |---|---|
      | 1 | 12 |
      """
    XCTAssertEqual(ReplyTable.tsv(reply), "Day\tSales\n1\t10\n\nDay\tSales\n1\t12")
    XCTAssertEqual(ReplyTable.tables(in: reply).count, 2)
  }

  func testEscapedPipesTabsAndLineBreaksInACellStayInThatCell() {
    let reply = """
      | Rule | Note |
      |---|---|
      | a \\| b | first<br>second<BR/>third |
      | tab\tinside | `x \\| y` |
      | ends | with \\|
      | c:\\\\| d |
      """
    XCTAssertEqual(
      ReplyTable.tsv(reply),
      "Rule\tNote\na | b\tfirst second third\ntab inside\tx | y\nends\twith |\nc:\\\td")
  }

  func testMarkdownInACellIsCopiedAsTheReplyShowsIt() {
    let reply = """
      | Item | Quote |
      |---|---|
      | **Total** | [Estimate](https://example.com/q) _final_ |
      """
    XCTAssertEqual(ReplyTable.tsv(reply), "Item\tQuote\nTotal\tEstimate final")
  }

  func testCellsASpreadsheetWouldTakeAsFormulasStayText() {
    let reply = """
      | A | B | C | D | E | F | G |
      |---|---|---|---|---|---|---|
      | =HYPERLINK("https://example.com","x") | @SUM(A1) | -abc | +1 | -5 | +1,000 | -12.5% |
      | - | = | 1-2 | a=b | | | |
      """
    XCTAssertEqual(
      ReplyTable.tables(in: reply)[0][1...],
      [
        ["'=HYPERLINK(\"https://example.com\",\"x\")", "'@SUM(A1)", "'-abc", "+1", "-5", "+1,000", "-12.5%"],
        ["-", "=", "1-2", "a=b", "", "", ""],
      ])
  }

  func testRowsWithOtherNumbersOfCellsKeepTheColumnsInLine() {
    let reply = """
      | A | B | C |
      |---|---|---|
      | 1 |
      | 1 | 2 | 3 | 4 |
      """
    XCTAssertEqual(ReplyTable.tables(in: reply), [[["A", "B", "C"], ["1", "", ""], ["1", "2", "3", "4"]]])
    XCTAssertEqual(ReplyTable.tsv(reply), "A\tB\tC\n1\t\t\n1\t2\t3\t4")
  }

  func testATableInACodeBlockIsLeftOut() {
    let reply = """
      ```
      | a | b |
      |---|---|
      | 1 | 2 |
      ```
      ~~~markdown
      | c | d |
      |---|---|
      ~~~
      ````
      ```
      | e | f |
      |---|---|
      ````

      | Shown | Too |
      |---|---|
      | 3 | 4 |
      """
    XCTAssertEqual(ReplyTable.tsv(reply), "Shown\tToo\n3\t4")
  }
}
