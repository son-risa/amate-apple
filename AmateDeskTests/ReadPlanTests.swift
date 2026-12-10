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
      [5] RadioButton:TabButton "Sheet 2" [selected]
      [6] DisclosureTriangle [collapsed]
      [7] Button "Delete"
      [8] ## Summary
      [9] - Item
      [10] Link "Open"
      [11] TextField = "x" [settable]
      [12] RadioButton "Option"
    """

  /// Rows and cells with a control inside, a table in a web page and a slider.
  private static let nested = """
    Window "Tasks":
      [1] Table "Tasks"
        [2] Row
          [3] Cell
            [4] CheckBox [unchecked]
        [5] Row
          [6] Cell = "Plain"
      [7] WebArea
        [8] Table
          [9] Row
      [10] Slider = "5" [settable]
    """

  private func context(
    paused: Bool = false, locked: Bool = false, elements: [Int: ReadPlan.Element] = ReadPlan.elements(in: tree),
    exists: Bool = true, bundleID: String = "com.apple.iWork.Numbers", running: Bool = true
  ) -> ReadPlan.Context {
    var settings = DeskSettings()
    try? settings.apps.add(Self.numbers)
    settings.paused = paused
    return ReadPlan.Context(
      settings: settings, isLocked: locked, now: Date(), elements: elements, bundleID: { _ in exists ? bundleID : nil },
      isRunning: { _, _ in running })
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

  func testAnotherAppAtTheListedPathIsRefused() {
    XCTAssertEqual(
      ReadPlan.line(for: request(.look), id: 7, in: context(bundleID: "com.example.other")), .failure(.appMoved))
    XCTAssertNoThrow(
      try ReadPlan.line(for: request(.look), id: 7, in: context(bundleID: "COM.APPLE.IWORK.NUMBERS")).get())
  }

  /// desk would open an app that is not running; reading never does.
  func testAnAppThatIsNotOpenIsRefused() {
    XCTAssertEqual(ReadPlan.line(for: request(.look), id: 7, in: context(running: false)), .failure(.notRunning))
  }

  /// Only the copy at the listed path counts; desk would open that one if another copy is what runs.
  func testTheAppMustBeRunningFromItsListedPath() throws {
    var settings = DeskSettings()
    try settings.apps.add(Self.numbers)
    let context = ReadPlan.Context(
      settings: settings, isLocked: false, now: Date(), elements: [:], bundleID: { _ in "com.apple.iWork.Numbers" },
      isRunning: { bundleID, path in bundleID == "com.apple.iWork.Numbers" && path == "/Applications/Old/Numbers.app" })
    XCTAssertEqual(ReadPlan.line(for: request(.look), id: 7, in: context), .failure(.notRunning))
    var listed = context
    listed.isRunning = { _, path in path == Self.numbers.path }
    XCTAssertNoThrow(try ReadPlan.line(for: request(.look), id: 7, in: listed).get())
  }

  /// The tests run inside AMATE Desk, so it is running from its own path and from no other.
  func testARunningAppIsFoundByItsPath() throws {
    let own = NSRunningApplication.current
    let bundleID = try XCTUnwrap(own.bundleIdentifier)
    let path = try XCTUnwrap(own.bundleURL).path
    XCTAssertTrue(ReadPlan.isRunning(bundleID: bundleID, at: path))
    XCTAssertTrue(ReadPlan.isRunning(bundleID: bundleID, at: path + "/Contents/.."))
    let copy = FileManager.default.temporaryDirectory.appending(path: "ReadPlanTests-\(UUID().uuidString).app")
    try FileManager.default.createDirectory(at: copy, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: copy) }
    XCTAssertFalse(ReadPlan.isRunning(bundleID: bundleID, at: copy.path))
  }

  /// An app put in place of the listed one is seen at once, not after AMATE Desk restarts.
  func testTheBundleIDIsReadAfreshEachTime() throws {
    let app = FileManager.default.temporaryDirectory.appending(path: "ReadPlanTests-\(UUID().uuidString).app")
    let contents = app.appending(path: "Contents")
    try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: app) }
    for bundleID in ["com.example.first", "com.example.second"] {
      XCTAssertTrue(
        NSDictionary(dictionary: ["CFBundleIdentifier": bundleID, "CFBundlePackageType": "APPL"])
          .write(to: contents.appending(path: "Info.plist"), atomically: true))
      XCTAssertEqual(ReadPlan.bundleID(at: app.path), bundleID)
    }
    XCTAssertNil(ReadPlan.bundleID(at: app.appending(path: "missing").path))
  }

  /// desk clicks a point on a row or cell, and the point may land on what is inside it.
  func testARowOrCellWithAControlInsideIsNotChosen() throws {
    let nested = context(elements: ReadPlan.elements(in: Self.nested))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 3), id: 7, in: nested), .failure(.holdsControl))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 2), id: 7, in: nested), .failure(.holdsControl))
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 5), id: 7, in: nested).get())
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 6), id: 7, in: nested).get())
  }

  func testARowInAWebPageIsNotChosen() {
    let nested = context(elements: ReadPlan.elements(in: Self.nested))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 9), id: 7, in: nested), .failure(.insideWebPage))
  }

  func testARowTooDeepToReadIsNotChosen() {
    let deep = String(repeating: "  ", count: ReadPlan.deepestIndent) + "[1] Row"
    XCTAssertEqual(
      ReadPlan.line(for: request(.choose, element: 1), id: 7, in: context(elements: ReadPlan.elements(in: deep))),
      .failure(.holdsControl))
  }

  /// desk leaves out what does not fit in a look and writes a note in its place; whatever was left out
  /// may be a control. The note sits among the children of the row it cuts, so Cell 6 is whole.
  func testARowWhoseInsideWasLeftOutIsNotChosen() throws {
    let cut = context(
      elements: ReadPlan.elements(
        in: """
          [1] Table "Tasks"
            [2] Row
              … 3 more not shown; the observation size limit was reached
            [5] Row
              [6] Cell = "x"
              … 2 more not shown; the observation size limit was reached
            [9] Row
              [10] Cell = "y"
          """))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 2), id: 7, in: cut), .failure(.holdsControl))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 5), id: 7, in: cut), .failure(.holdsControl))
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 6), id: 7, in: cut).get())
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 9), id: 7, in: cut).get())
  }

  /// Only text, pictures and plain groups may sit inside a row or cell that is chosen; any other role,
  /// and any part marked as taking a value or another action, keeps it from being chosen.
  func testARowHoldingAnythingButTextAndPicturesIsNotChosen() throws {
    let rows = context(
      elements: ReadPlan.elements(
        in: """
          [1] Table
            [2] Row
              [3] Cell
                [4] LevelIndicator = "3"
            [5] Row
              [6] Cell
                [7] Toggle [unchecked]
            [8] Row
              [9] Cell
                [10] StaticText "Rent"
                [11] Image "Paid"
            [12] Row
              [13] Image "Rating" <Increment,Decrement>
            [14] Row
              [15] Group [focused settable]
          """))
    for element in [2, 3, 5, 6, 12, 14] {
      XCTAssertEqual(
        ReadPlan.line(for: request(.choose, element: element), id: 7, in: rows), .failure(.holdsControl), "\(element)")
    }
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 8), id: 7, in: rows).get())
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 9), id: 7, in: rows).get())
  }

  /// An app's own actions are written as the app names them, and keep a row from being chosen like any other.
  func testARowHoldingAPartWithTheAppsOwnActionIsNotChosen() {
    let rows = context(
      elements: ReadPlan.elements(
        in: """
          [1] Table
            [2] Row
              [3] StaticText "Invoice" <Name:Archive>
            [4] Row
              [5] StaticText "Plain"
          """))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 2), id: 7, in: rows), .failure(.holdsControl))
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 4), id: 7, in: rows).get())
  }

  /// A click on a row or cell that itself takes a value may start editing it.
  func testARowOrCellThatTakesAValueItselfIsNotChosen() {
    let rows = context(
      elements: ReadPlan.elements(
        in: """
          [1] Table
            [2] Row
              [3] Cell = "a" [settable]
              [4] Cell = "b"
            [5] Row [selected settable]
          """))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 3), id: 7, in: rows), .failure(.holdsControl))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 2), id: 7, in: rows), .failure(.holdsControl))
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 5), id: 7, in: rows), .failure(.holdsControl))
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 4), id: 7, in: rows).get())
  }

  /// Outline rows in Mail and Notes carry the triangle that opens them.
  func testARowWithItsDisclosureTriangleIsChosen() {
    let rows = context(
      elements: ReadPlan.elements(
        in: """
          [1] Outline
            [2] Row:OutlineRow
              [3] Cell
                [4] DisclosureTriangle [collapsed]
                [5] StaticText "Inbox"
          """))
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 2), id: 7, in: rows).get())
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 3), id: 7, in: rows).get())
  }

  /// A control next to a row, not inside it, does not keep the row from being chosen.
  func testARowFollowedByAControlBesideItIsChosen() throws {
    let rows = context(
      elements: ReadPlan.elements(
        in: """
          [1] Table
            [2] Row
              [3] Cell = "a"
            [4] Button "Add"
          """))
    XCTAssertNoThrow(try ReadPlan.line(for: request(.choose, element: 2), id: 7, in: rows).get())
  }

  /// Rich text after `markdown:` runs on over lines of its own and writes a link as `[label](<url>)`, so a
  /// line there can start with the id of a real row further down; which one desk means is not known.
  func testAnIdOnTwoLinesIsNeitherChosenNorScrolled() {
    let elements = ReadPlan.elements(
      in: """
        Window "Notes":
          [1] Table "Notes"
            [2] Row
              [3] StaticText markdown:
                see the list
                [12](<https://example.test/b>)
            [12] Row
              [13] Cell = "x"
        """)
    XCTAssertEqual(elements[12], .init(role: "", subrole: nil))
    let notes = context(elements: elements)
    XCTAssertEqual(ReadPlan.line(for: request(.choose, element: 12), id: 7, in: notes), .failure(.notReadable(role: "")))
    XCTAssertEqual(
      ReadPlan.line(for: request(.scroll, element: 12, direction: .down), id: 7, in: notes),
      .failure(.notScrollable(role: "")))
  }

  func testOnlyContainersAreScrolled() {
    let nested = context(elements: ReadPlan.elements(in: Self.nested))
    XCTAssertNoThrow(try ReadPlan.line(for: request(.scroll, element: 7, direction: .down), id: 7, in: nested).get())
    XCTAssertEqual(
      ReadPlan.line(for: request(.scroll, element: 10, direction: .up), id: 7, in: nested),
      .failure(.notScrollable(role: "Slider")))
    XCTAssertEqual(
      ReadPlan.line(for: request(.scroll, element: 7, direction: .down), id: 7, in: context()),
      .failure(.notScrollable(role: "Button")))
    XCTAssertEqual(
      ReadPlan.line(for: request(.scroll, direction: .down), id: 7, in: nested), .failure(.noScrollTarget))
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
    let context = ReadPlan.Context(
      settings: settings, isLocked: false, now: Date(), elements: [:], bundleID: { _ in "com.example.odd" },
      isRunning: { _, _ in true })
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
