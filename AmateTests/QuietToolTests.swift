import XCTest

@testable import Amate

/// The tools the agent calls to end its turn without a reply are not shown as rows in the
/// conversation and are not counted with the tools it used (REQ-189, as AMATE's web does).
final class QuietToolTests: XCTestCase {
  private func item(_ kind: String, tool: String, call: String, seq: Int) throws -> Item {
    let json =
      #"{"kind":"\#(kind)","createdAt":\#(seq),"seq":\#(seq),"callId":"\#(call)","tool":"\#(tool)"}"#
    return try JSONDecoder().decode(Item.self, from: Data(json.utf8))
  }

  func testQuietToolsAreNotWorkRows() throws {
    for tool in ["finish_silently", "stay_silent"] {
      XCTAssertFalse(NativeWorkItem.supports(try item("ToolCall", tool: tool, call: "c", seq: 1)), tool)
      XCTAssertFalse(
        NativeWorkItem.supports(try item("ToolResult", tool: tool, call: "c", seq: 2)), tool)
    }
  }

  func testOtherToolsStayAndOnlyTheyAreListed() throws {
    let transcript = [
      try item("ToolCall", tool: "bash", call: "a", seq: 1),
      try item("ToolResult", tool: "bash", call: "a", seq: 2),
      try item("ToolCall", tool: "finish_silently", call: "b", seq: 3),
      try item("ToolResult", tool: "finish_silently", call: "b", seq: 4),
      try item("ToolCall", tool: "stay_silent", call: "c", seq: 5),
    ]
    let rows = NativeWorkItem.items(transcript)
    XCTAssertEqual(rows.map { $0.entry.tool }, ["bash"])
    XCTAssertEqual(rows.first?.result?.tool, "bash")
  }

  /// Only the calls and their results are left out, as on the web: other kinds of entry that happen
  /// to carry one of these names stay.
  func testOnlyCallsAndResultsAreLeftOut() throws {
    let json =
      #"{"kind":"Reasoning","createdAt":1,"seq":1,"tool":"stay_silent","text":"Nothing to add."}"#
    let thinking = try JSONDecoder().decode(Item.self, from: Data(json.utf8))
    XCTAssertTrue(NativeWorkItem.supports(thinking))
  }
}
