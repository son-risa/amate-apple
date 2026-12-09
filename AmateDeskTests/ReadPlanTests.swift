import XCTest

@testable import AmateDesk

/// The lines AMATE Desk writes to `desk serve`: only a look, or a scroll or a choice followed by a look.
final class ReadPlanTests: XCTestCase {
  private static let numbers = AppList.Entry(
    name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: "/Applications/Numbers.app")

  private static let tree = """
    Window "Budget":
      [1] Table "Costs"
        [2] Row
          [3] Cell = "Rent"
        [4] Row:OutlineRow
      [5] RadioButton:TabButton "Sheet 2" [selected] <Press>
      [6] DisclosureTriangle [collapsed] <Press>
      [7] Button "Delete" <Press>
      [8] ## Summary
      [9] - Item
      [10] Link "Open"
      [11] TextField = "x" [settable]
      [12] RadioButton "Option"
    """

  private func context(
    paused: Bool = false, locked: Bool = false, elements: [Int: ReadPlan.Element] = ReadPlan.elements(in: tree),
    exists: Bool = true
  ) -> ReadPlan.Context {
    var settings = DeskSettings()
    try? settings.apps.add(Self.numbers)
    settings.paused = paused
    return ReadPlan.Context(
      settings: settings, isLocked: locked, now: Date(), elements: elements, fileExists: { _ in exists })
  }

  private func request(
    _ step: DeskReadRequest.Step, app: String = "com.apple.iWork.Numbers", element: Int? = nil,
    direction: DeskReadRequest.Direction? = nil, deadline: Date = Date(timeIntervalSinceNow: 30)
  ) -> DeskReadRequest {
    DeskReadRequest(app: app, step: step, element: element, direction: direction, screenshot: true, deadline: deadline)
  }

  private func command(_ line: String) throws -> [String: Any] {
    XCTAssertFalse(line.contains("\n"))
    let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
    XCTAssertEqual(object["id"] as? Int, 7)
    return try XCTUnwrap(object["cmd"] as? [String: Any])
  }

  func testALookGoesToTheListedPathAsAWholeTree() throws {
    let line = try ReadPlan.line(for: request(.look), id: 7, in: context()).get()
    let cmd = try command(line)
    XCTAssertEqual(cmd["type"] as? String, "observe")
    XCTAssertEqual(cmd["app"] as? String, "/Applications/Numbers.app")
    XCTAssertEqual(cmd["diff"] as? Bool, false)
    XCTAssertEqual(cmd["tree"] as? Bool, true)
    XCTAssertEqual(cmd["screenshot"] as? Bool, true)
    XCTAssertEqual(Set(cmd.keys), ["type", "app", "diff", "tree", "screenshot"])
  }

  func testAScrollIsOneScrollThenALook() throws {
    let line = try ReadPlan.line(for: request(.scroll, element: 1, direction: .down), id: 7, in: context()).get()
    let cmd = try command(line)
    XCTAssertEqual(cmd["type"] as? String, "act")
    XCTAssertEqual(cmd["observe"] as? Bool, true)
    XCTAssertEqual(cmd["diff"] as? Bool, false)
    let actions = try XCTUnwrap(cmd["actions"] as? [[String: Any]])
    XCTAssertEqual(actions.count, 1)
    XCTAssertEqual(actions[0]["type"] as? String, "scroll")
    XCTAssertEqual(actions[0]["direction"] as? String, "down")
    XCTAssertEqual((actions[0]["target"] as? [String: Any])?["index"] as? Int, 1)
    XCTAssertEqual(Set(actions[0].keys), ["type", "direction", "target"])
  }

  func testAChoiceClicksOnlyRowsCellsTabsAndDisclosureTriangles() throws {
    for element in [2, 3, 4, 5, 6] {
      let line = try ReadPlan.line(for: request(.choose, element: element), id: 7, in: context()).get()
      let actions = try XCTUnwrap(try command(line)["actions"] as? [[String: Any]])
      XCTAssertEqual(actions.count, 1)
      XCTAssertEqual(actions[0]["type"] as? String, "click")
      XCTAssertEqual(Set(actions[0].keys), ["type", "target"])
    }
    for element in [1, 7, 8, 9, 10, 11, 12] {
      guard case .failure(.notReadable) = ReadPlan.line(for: request(.choose, element: element), id: 7, in: context())
      else { return XCTFail("element \(element) was chosen") }
    }
  }

  func testAnElementNotInTheLatestLookIsRefused() {
    XCTAssertEqual(
      ReadPlan.line(for: request(.choose, element: 99), id: 7, in: context()), .failure(.unknownElement))
    XCTAssertEqual(
      ReadPlan.line(for: request(.choose, element: 2), id: 7, in: context(elements: [:])), .failure(.unknownElement))
  }

  func testAStepWithoutItsFieldsIsRefused() {
    XCTAssertEqual(ReadPlan.line(for: request(.scroll), id: 7, in: context()), .failure(.missingField))
    XCTAssertEqual(ReadPlan.line(for: request(.choose), id: 7, in: context()), .failure(.missingField))
  }

  func testNothingRunsWhilePausedLockedOrForAnAppNotListed() {
    XCTAssertEqual(ReadPlan.line(for: request(.look), id: 7, in: context(paused: true)), .failure(.paused))
    XCTAssertEqual(ReadPlan.line(for: request(.look), id: 7, in: context(locked: true)), .failure(.locked))
    XCTAssertEqual(
      ReadPlan.line(for: request(.look, app: "com.apple.Safari"), id: 7, in: context()), .failure(.notListed))
    XCTAssertEqual(
      ReadPlan.line(for: request(.look, app: "/Applications/Numbers.app"), id: 7, in: context()), .failure(.notListed))
  }

  func testAnAppNoLongerAtItsListedPathIsRefused() {
    XCTAssertEqual(ReadPlan.line(for: request(.look), id: 7, in: context(exists: false)), .failure(.appMoved))
  }

  func testAStepPastItsDeadlineIsRefused() {
    XCTAssertEqual(
      ReadPlan.line(for: request(.look, deadline: Date(timeIntervalSinceNow: -1)), id: 7, in: context()),
      .failure(.pastDeadline))
  }

  /// A path is the person's choice, but a line break in it must still not start a second command.
  func testALineBreakInThePathStaysInsideTheOneLine() throws {
    var settings = DeskSettings()
    try settings.apps.add(.init(name: "Odd", bundleID: "com.example.odd", path: "/Applications/a\n{\"id\":1}.app"))
    let context = ReadPlan.Context(settings: settings, isLocked: false, now: Date(), elements: [:], fileExists: { _ in true })
    let line = try ReadPlan.line(for: request(.look, app: "com.example.odd"), id: 7, in: context).get()
    XCTAssertEqual(try command(line)["app"] as? String, "/Applications/a\n{\"id\":1}.app")
  }

  func testTheRolesAreReadFromTheTree() {
    let elements = ReadPlan.elements(in: Self.tree)
    XCTAssertEqual(elements[3], .init(role: "Cell", subrole: nil))
    XCTAssertEqual(elements[4], .init(role: "Row", subrole: "OutlineRow"))
    XCTAssertEqual(elements[5], .init(role: "RadioButton", subrole: "TabButton"))
    XCTAssertEqual(elements[8], .init(role: "", subrole: nil))
    XCTAssertEqual(elements[9], .init(role: "", subrole: nil))
    XCTAssertEqual(elements.count, 12)
  }
}
