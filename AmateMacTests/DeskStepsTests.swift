import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest

@testable import Amate

private let numbers = DeskStatus.ListedApp(name: "Numbers", bundleID: "com.apple.iWork.Numbers")

private func readyStatus(apps: [DeskStatus.ListedApp] = [numbers], paused: Bool = false) -> DeskStatus {
  DeskStatus(
    linkVersion: DeskLink.version, appVersion: "0.1.0",
    permissions: DeskPermissions(accessibility: true, screenRecording: true), runsInBackground: true, paused: paused,
    listedApps: apps)
}

private func call(_ id: String = "c1", name: String = DeskTool.name, _ arguments: String = #"{"app":"com.apple.iWork.Numbers","step":"look"}"#)
  -> DeskToolCall
{
  DeskToolCall(callID: id, name: name, arguments: Data(arguments.utf8))
}

/// `count` lines that pass DeskJournal's checks: each an entry carrying the hash of the line before.
private func chain(_ count: Int) throws -> Data {
  let encoder = JSONEncoder()
  encoder.dateEncodingStrategy = .iso8601
  var previous = ""
  var out = Data()
  for seq in 1...count {
    let line = try encoder.encode(
      DeskJournal.Entry(
        seq: seq, time: Date(), phase: .after, runID: "r0", callID: "c\(seq)", outcome: "done", previous: previous))
    previous = DeskJournal.hash(line)
    out += line + Data([0x0A])
  }
  return out
}

/// The tool AMATE for Mac declares, and how its calls are read from a run's events.
final class DeskToolTests: XCTestCase {
  func testTheToolIsOfferedOnlyWhenAMATEDeskIsReadyWithApps() throws {
    let tool = try XCTUnwrap(DeskTool.declaration(for: .ready(readyStatus())))
    XCTAssertEqual(tool["name"] as? String, "ui__mac_desk_read")
    XCTAssertEqual(tool["timeoutMs"] as? Int, 60_000)
    let schema = try XCTUnwrap(tool["inputSchema"] as? [String: Any])
    let app = try XCTUnwrap((schema["properties"] as? [String: Any])?["app"] as? [String: Any])
    XCTAssertEqual(app["enum"] as? [String], ["com.apple.iWork.Numbers"])
    XCTAssertTrue((tool["description"] as? String ?? "").contains("Numbers (com.apple.iWork.Numbers)"))
    XCTAssertNoThrow(try JSONSerialization.data(withJSONObject: tool))

    XCTAssertNil(DeskTool.declaration(for: .ready(readyStatus(paused: true))))
    XCTAssertNil(DeskTool.declaration(for: .ready(readyStatus(apps: []))))
    var notSaved = readyStatus()
    notSaved.pauseNotSaved = true
    XCTAssertNil(DeskTool.declaration(for: .ready(notSaved)))
    XCTAssertNil(DeskTool.declaration(for: .needsSetup(readyStatus())))
    XCTAssertNil(DeskTool.declaration(for: .unreachable))
  }

  /// The assistant is told which Mac the tool reads, by the name the person gave it in Sharing.
  func testTheDescriptionNamesThisMac() {
    XCTAssertTrue(DeskTool.description(apps: [numbers], mac: "Studio Mac").contains(#"Mac named "Studio Mac""#))
    XCTAssertFalse(ThisMac.current.name.isEmpty)
    XCTAssertEqual(ThisMac.current.windowID, ThisMac.current.windowID)
    let quoted = DeskTool.description(apps: [numbers], mac: "Ann's \"Studio\"\nMac")
    XCTAssertTrue(quoted.contains(#"Mac named "Ann's 'Studio' Mac""#), quoted)
  }

  func testTheDescriptionStaysWithinTheServersLimit() {
    let apps = (0..<200).map { DeskStatus.ListedApp(name: String(repeating: "N", count: 40), bundleID: "com.example.app\($0)") }
    XCTAssertLessThanOrEqual(DeskTool.description(apps: apps, mac: String(repeating: "M", count: 63)).count, 2_000)
  }

  func testArgumentsBecomeAStepWithAMATEsOwnDeadline() throws {
    let seen = Date()
    let request = try XCTUnwrap(
      DeskTool.request(
        from: Data(#"{"app":"com.apple.iWork.Numbers","step":"scroll","element":3,"direction":"down"}"#.utf8), seenAt: seen))
    XCTAssertEqual(
      request,
      DeskReadRequest(
        app: "com.apple.iWork.Numbers", step: .scroll, element: 3, direction: .down, screenshot: nil,
        deadline: seen.addingTimeInterval(45)))
  }

  func testArgumentsOutsideTheSchemaAreRefused() {
    for arguments in [
      #"{"app":"com.apple.iWork.Numbers","step":"look","deadline":"2099-01-01"}"#,
      #"{"app":"com.apple.iWork.Numbers","step":"type"}"#,
      #"{"app":"com.apple.iWork.Numbers","step":"choose","element":"3"}"#,
      #"{"step":"look"}"#,
      #"{"code":"desk.click()"}"#,
      "not json",
    ] {
      XCTAssertNil(DeskTool.request(from: Data(arguments.utf8), seenAt: Date()), arguments)
    }
  }

  /// AMATE sends a call as one start event whose args are its record without the tool's name
  /// (amate src/agent/agent-tools/record.ts recordCall, src/api/routes/run-events.ts toolEvent).
  func testACallIsReadFromItsStartEvent() throws {
    var reader = DeskCallReader()
    let found = try XCTUnwrap(
      reader.read(
        Data(
          #"{"type":"TOOL_CALL_START","toolCallId":"c1","toolCallName":"ui__mac_desk_read","args":{"client":true,"args":{"app":"com.apple.iWork.Numbers","step":"look"}}}"#
            .utf8)))
    XCTAssertEqual(found.callID, "c1")
    XCTAssertEqual(found.name, DeskTool.name)
    XCTAssertNotNil(DeskTool.request(from: found.arguments, seenAt: Date()))
  }

  func testARetriedCallIsReadToo() throws {
    var reader = DeskCallReader()
    let found = try XCTUnwrap(
      reader.read(
        Data(
          #"{"type":"TOOL_CALL_START","toolCallId":"c1","toolCallName":"ui__mac_desk_read","args":{"client":true,"args":{"app":"com.google.Chrome","step":"look","screenshot":true},"retrySafe":false}}"#
            .utf8)))
    let request = try XCTUnwrap(DeskTool.request(from: found.arguments, seenAt: Date()))
    XCTAssertEqual(request.app, "com.google.Chrome")
    XCTAssertEqual(request.screenshot, true)
  }

  func testACallIsReadFromArgumentDeltas() throws {
    var reader = DeskCallReader()
    XCTAssertNil(reader.read(Data(#"{"type":"TOOL_CALL_START","toolCallId":"c2","toolCallName":"ui__mac_desk_read"}"#.utf8)))
    XCTAssertNil(reader.read(Data(#"{"type":"TOOL_CALL_ARGS","toolCallId":"c2","delta":"{\"app\":\"com.apple.iWork.Numbers\","}"#.utf8)))
    XCTAssertNil(reader.read(Data(#"{"type":"TOOL_CALL_ARGS","toolCallId":"c2","delta":"\"step\":\"look\"}"}"#.utf8)))
    let found = try XCTUnwrap(reader.read(Data(#"{"type":"TOOL_CALL_END","toolCallId":"c2"}"#.utf8)))
    XCTAssertNotNil(DeskTool.request(from: found.arguments, seenAt: Date()))
  }

  func testAnInsertedMessageIsSeenInTheRunsActivity() {
    var reader = DeskCallReader()
    _ = reader.read(Data(#"{"type":"CUSTOM","name":"run","value":{"status":"running","activity":[{"kind":"ToolCall"}]}}"#.utf8))
    XCTAssertFalse(reader.sawInsertedMessage)
    _ = reader.read(
      Data(#"{"type":"CUSTOM","name":"run","value":{"status":"running","activity":[{"kind":"SteeringMessage","seq":4}]}}"#.utf8))
    XCTAssertTrue(reader.sawInsertedMessage)
  }
}

/// Which calls this Mac runs at all.
final class DeskRunTableTests: XCTestCase {
  private let start = ContinuousClock.now

  func testOnlyRunsSentHereAreAnswered() {
    var table = DeskRunTable()
    XCTAssertEqual(table.admit(call(), in: "r1", at: start), .notSentHere)
    table.sent("r1", at: start)
    XCTAssertNil(table.admit(call(), in: "r1", at: start))
  }

  func testARunExpiresAfterFiveMinutes() {
    var table = DeskRunTable()
    table.sent("r1", at: start)
    XCTAssertNil(table.admit(call("c1"), in: "r1", at: start + .seconds(299)))
    XCTAssertEqual(table.admit(call("c2"), in: "r1", at: start + .seconds(301)), .expired)
  }

  func testACallRunsOnce() {
    var table = DeskRunTable()
    table.sent("r1", at: start)
    XCTAssertNil(table.admit(call("c1"), in: "r1", at: start))
    XCTAssertEqual(table.admit(call("c1"), in: "r1", at: start), .repeatedCall)
  }

  /// A retry of the run keeps its id and its tools, so nothing after a bad end runs again.
  func testAfterAStepEndsBadlyTheRunIsRefused() {
    for outcome in [DeskRunResult.Outcome.timedOut, .stopped, .failed] {
      var table = DeskRunTable()
      table.sent("r1", at: start)
      table.stepEnded(outcome, in: "r1")
      XCTAssertEqual(table.admit(call(), in: "r1", at: start), .endedBefore)
    }
    for outcome in [DeskRunResult.Outcome.done, .refused] {
      var table = DeskRunTable()
      table.sent("r1", at: start)
      table.stepEnded(outcome, in: "r1")
      XCTAssertNil(table.admit(call(), in: "r1", at: start))
    }
  }

  func testAfterAnInsertedMessageTheRunIsRefused() {
    var table = DeskRunTable()
    table.sent("r1", at: start)
    table.messageInserted(into: "r1")
    XCTAssertEqual(table.admit(call(), in: "r1", at: start), .messageInserted)
  }

  func testAnotherToolNameIsRefused() {
    var table = DeskRunTable()
    table.sent("r1", at: start)
    XCTAssertEqual(table.admit(call(name: "ui__mac_desk"), in: "r1", at: start), .wrongTool)
  }
}

/// The record of steps kept on this Mac.
final class DeskJournalTests: XCTestCase {
  private var url: URL!

  override func setUpWithError() throws {
    url = FileManager.default.temporaryDirectory.appending(path: "DeskJournalTests-\(UUID().uuidString)/steps.jsonl")
  }

  override func tearDownWithError() throws {
    try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
  }

  private let request = DeskReadRequest(
    app: "com.apple.iWork.Numbers", step: .choose, element: 2, screenshot: true, deadline: Date())

  private func entries() throws -> [DeskJournal.Entry] {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return try DeskJournal.lines(at: url).map { try decoder.decode(DeskJournal.Entry.self, from: $0) }
  }

  func testEachLineCarriesTheHashOfTheOneBefore() throws {
    let journal = try DeskJournal(url: url)
    try journal.before(request, runID: "r1", callID: "c1", elementLine: "Row \"Rent\"")
    try journal.after(
      DeskRunResult(outcome: .done, message: "", appName: "Numbers", tree: "[1] Row \"Secret\"", screenshotPNG: Data([1])),
      runID: "r1", callID: "c1")
    let lines = try DeskJournal.lines(at: url)
    let written = try entries()
    XCTAssertEqual(written.map(\.seq), [1, 2])
    XCTAssertEqual(written.map(\.phase), [.before, .after])
    XCTAssertEqual(written[0].previous, "")
    XCTAssertEqual(written[1].previous, DeskJournal.hash(lines[0]))
    XCTAssertEqual(written[0].elementLine, "Row \"Rent\"")
    XCTAssertFalse(String(decoding: try Data(contentsOf: url), as: UTF8.self).contains("Secret"))
  }

  /// Each line names the Mac and the launch that wrote it; nothing kept from one launch to the next.
  func testEachLineNamesTheMacAndTheWindow() throws {
    try DeskJournal(url: url, mac: ThisMac(name: "Studio Mac", windowID: "w1"))
      .before(request, runID: "r1", callID: "c1", elementLine: nil)
    let reopened = try DeskJournal(url: url, mac: ThisMac(name: "Studio Mac", windowID: "w2"))
    try reopened.before(request, runID: "r1", callID: "c2", elementLine: nil)
    let written = try entries()
    XCTAssertEqual(written.map(\.phase), [.before, .unknown, .before])
    XCTAssertEqual(written.map(\.mac), ["Studio Mac", "Studio Mac", "Studio Mac"])
    XCTAssertEqual(written.map(\.window), ["w1", "w2", "w2"])
  }

  func testAStepLeftOpenIsMarkedUnknownAtTheNextLaunch() throws {
    try DeskJournal(url: url).before(request, runID: "r1", callID: "c1", elementLine: nil)
    let reopened = try DeskJournal(url: url)
    let written = try entries()
    XCTAssertEqual(written.map(\.phase), [.before, .unknown])
    XCTAssertEqual(written[1].callID, "c1")
    XCTAssertEqual(written[1].seq, 2)
    XCTAssertEqual(reopened.count, 2)
    _ = try DeskJournal(url: url)
    XCTAssertEqual(try entries().count, 2)
  }

  func testNoStepIsWrittenPastTheLimit() throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try chain(DeskJournal.lineLimit).write(to: url)
    let journal = try DeskJournal(url: url)
    XCTAssertTrue(journal.isFull)
    XCTAssertThrowsError(try journal.before(request, runID: "r1", callID: "c1", elementLine: nil))
  }

  /// A record that was changed or cut is not opened, so the tool is not offered.
  func testABrokenJournalIsNotOpened() throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let good = try chain(2)
    let lines = good.split(separator: 0x0A).map { Data($0) }
    let broken: [String: Data] = [
      "a line that is not an entry": good + Data("{}\n".utf8),
      "a line taken out": lines[1] + Data([0x0A]),
      "a line cut short": good.dropLast(),
    ]
    for (what, data) in broken {
      try data.write(to: url)
      XCTAssertThrowsError(try DeskJournal(url: url), what)
    }
    try good.write(to: url)
    XCTAssertNoThrow(try DeskJournal(url: url))
  }
}

/// A call answered end to end, with AMATE Desk stood in for.
@MainActor
final class DeskStepsTests: XCTestCase {
  private var url: URL!

  override func setUp() async throws {
    url = FileManager.default.temporaryDirectory.appending(path: "DeskStepsTests-\(UUID().uuidString)/steps.jsonl")
  }

  override func tearDown() async throws {
    try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
  }

  private func makeSteps(_ run: @escaping @Sendable (DeskReadRequest) async -> DeskRunResult?) throws -> DeskSteps {
    let link = DeskLinkClient { readyStatus() }
    let steps = DeskSteps(link: link, journal: try DeskJournal(url: url), runStep: run)
    steps.sent("r1")
    return steps
  }

  func testAStepIsRecordedBeforeItRunsAndAfterBeforeItIsAnswered() async throws {
    let url = url!
    let png = try Self.png()
    let linesWhenRun = Counter()
    let steps = try makeSteps { _ in
      linesWhenRun.set((try? DeskJournal.lines(at: url).count) ?? -1)
      return DeskRunResult(outcome: .done, message: "", appName: "Numbers", tree: "[1] Row", screenshotPNG: png)
    }
    let answered1 = await steps.answer(call(), in: "r1")
    let body = try XCTUnwrap(answered1)
    XCTAssertEqual(linesWhenRun.value, 1)
    XCTAssertEqual(try DeskJournal.lines(at: url).count, 2)
    XCTAssertEqual(body["kind"] as? String, "client_result")
    XCTAssertEqual(body["callId"] as? String, "c1")
    // The Mac's name and window id go to the journal only, not to the server.
    XCTAssertEqual(Set(body.keys), ["kind", "callId", "result"])
    let result = try XCTUnwrap(body["result"] as? [String: Any])
    XCTAssertEqual(result["content"] as? String, "Numbers\n[1] Row")
    XCTAssertNil(result["isError"])
    let image = try XCTUnwrap((result["images"] as? [[String: String]])?.first)
    XCTAssertEqual(image["mimeType"], "image/jpeg")
    let jpeg = try XCTUnwrap(Data(base64Encoded: image["data"] ?? ""))
    XCTAssertEqual(Array(jpeg.prefix(2)), [0xFF, 0xD8])
  }

  func testARefusedCallNeverReachesAMATEDesk() async throws {
    let runs = Counter()
    let steps = try makeSteps { _ in
      runs.add()
      return DeskRunResult(outcome: .done, message: "")
    }
    let answered2 = await steps.answer(call(), in: "r2")
    let body = try XCTUnwrap(answered2)
    let result = try XCTUnwrap(body["result"] as? [String: Any])
    XCTAssertEqual(result["isError"] as? Bool, true)
    XCTAssertEqual(result["content"] as? String, DeskRunTable.Refusal.notSentHere.message)
    let answered3 = await steps.answer(call("c3", #"{"code":"x"}"#), in: "r1")
    let badArguments = try XCTUnwrap(answered3)
    XCTAssertEqual((badArguments["result"] as? [String: Any])?["isError"] as? Bool, true)
    XCTAssertEqual(runs.value, 0)
    XCTAssertEqual(try DeskJournal.lines(at: url).count, 0)
  }

  /// Tools the server runs itself appear in the same stream; they are not this Mac's to answer.
  func testAServerToolIsLeftAlone() async throws {
    let steps = try makeSteps { _ in DeskRunResult(outcome: .done, message: "") }
    let body = await steps.answer(call(name: "web_search"), in: "r1")
    XCTAssertNil(body)
  }

  func testAStoppedStepEndsTheRun() async throws {
    let runs = Counter()
    let steps = try makeSteps { _ in
      runs.add()
      return DeskRunResult(outcome: .stopped, message: "AMATE Desk was stopped.")
    }
    let answered4 = await steps.answer(call("c1"), in: "r1")
    let first = try XCTUnwrap(answered4)
    XCTAssertEqual((first["result"] as? [String: Any])?["isError"] as? Bool, true)
    let answered5 = await steps.answer(call("c2"), in: "r1")
    let second = try XCTUnwrap(answered5)
    XCTAssertEqual(
      (second["result"] as? [String: Any])?["content"] as? String, DeskRunTable.Refusal.endedBefore.message)
    XCTAssertEqual(runs.value, 1)
  }

  func testWithoutAJournalNoToolIsOffered() async {
    let steps = DeskSteps(link: DeskLinkClient { readyStatus() }, journal: nil)
    let tool = await steps.declaration()
    XCTAssertNil(tool)
  }

  /// Opening the journal failed at launch: the tool is not offered, and a call is refused for that reason.
  func testWithoutAJournalACallIsRefusedAsSuch() async throws {
    let runs = Counter()
    let steps = DeskSteps(
      link: DeskLinkClient { readyStatus() }, journal: nil,
      runStep: { _ in
        runs.add()
        return DeskRunResult(outcome: .done, message: "")
      })
    steps.sent("r1")
    let answered = await steps.answer(call(), in: "r1")
    XCTAssertEqual((answered?["result"] as? [String: Any])?["content"] as? String, DeskRunTable.Refusal.noJournal.message)
    XCTAssertEqual(runs.value, 0)
  }

  func testTheDeclarationNamesThisMac() async throws {
    let steps = DeskSteps(
      link: DeskLinkClient { readyStatus() }, journal: try DeskJournal(url: url),
      mac: ThisMac(name: "Studio Mac", windowID: "w1"))
    let tool = await steps.declaration()
    XCTAssertTrue((tool?["description"] as? String ?? "").contains(#"Mac named "Studio Mac""#))
  }

  /// Rich text after `markdown:` can hold a line starting with a real element's id; neither line is kept.
  func testAnIdOnTwoLinesNamesNothingInTheJournal() {
    let tree = """
      Window "Mail":
        [1] TextArea markdown:
      [7] TextField "Fake"
        [7] TextField "Real"
      """
    XCTAssertNil(DeskSteps.elementLine(7, in: tree))
    XCTAssertEqual(DeskSteps.elementLine(1, in: tree), "TextArea")
  }

  func testTheJournalKeepsOnlyTheElementsNameNotItsValue() {
    let tree = "Window \"Budget\":\n  [1] Table\n    [2] Cell \"Rent\" = \"120,000\"\n"
    XCTAssertEqual(DeskSteps.elementLine(2, in: tree), "Cell \"Rent\"")
    XCTAssertNil(DeskSteps.elementLine(9, in: tree))
  }

  /// desk's line also carries a description, placeholder and URL (which can hold a token); only the
  /// role and the name are kept.
  func testTheJournalKeepsOnlyTheRoleAndNameOfALine() {
    let tree = #"""
      Window "Login":
        [1] TextField:Search "Query" (search box) = "secret value" placeholder "Type the code" url "https://x.example/?token=abc" [focused settable] <AXConfirm>
        [2] Link (opens the page) url "https://x.example/?token=abc"
        [3] ## Pay for May
        [4] Button "OK" <AXPress>
      """#
    XCTAssertEqual(DeskSteps.elementLine(1, in: tree), #"TextField:Search "Query""#)
    XCTAssertEqual(DeskSteps.elementLine(2, in: tree), "Link")
    XCTAssertEqual(DeskSteps.elementLine(3, in: tree), "##")
    XCTAssertEqual(DeskSteps.elementLine(4, in: tree), #"Button "OK""#)
  }

  func testAfterAnInsertedMessageTheNextCallDoesNotRun() async throws {
    let runs = Counter()
    let steps = try makeSteps { _ in
      runs.add()
      return DeskRunResult(outcome: .done, message: "")
    }
    let event = #"{"type":"CUSTOM","name":"run","value":{"status":"running","activity":[{"kind":"SteeringMessage","seq":4}]}}"#
    XCTAssertNil(steps.read(Data(event.utf8), in: "r1"))
    let answered = await steps.answer(call(), in: "r1")
    XCTAssertEqual(
      (answered?["result"] as? [String: Any])?["content"] as? String, DeskRunTable.Refusal.messageInserted.message)
    XCTAssertEqual(runs.value, 0)
  }

  /// The "after" could not be written: the step's result is not given back, and the run ends.
  func testAStepWhoseAfterCannotBeWrittenEndsTheRun() async throws {
    let url = url!
    let runs = Counter()
    let steps = try makeSteps { _ in
      runs.add()
      try? FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: url.path)
      return DeskRunResult(outcome: .done, message: "", appName: "Numbers", tree: "[1] Row")
    }
    let first = await steps.answer(call("c1"), in: "r1")
    XCTAssertEqual((first?["result"] as? [String: Any])?["isError"] as? Bool, true)
    try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path)
    let second = await steps.answer(call("c2"), in: "r1")
    XCTAssertEqual(
      (second?["result"] as? [String: Any])?["content"] as? String, DeskRunTable.Refusal.endedBefore.message)
    XCTAssertEqual(runs.value, 1)
  }

  /// The last write did not finish (no newline at the end), so no "before" can be added after it.
  func testAJournalThatCannotBeWrittenRefusesTheStep() async throws {
    let runs = Counter()
    let steps = try makeSteps { _ in
      runs.add()
      return DeskRunResult(outcome: .done, message: "")
    }
    let handle = try FileHandle(forWritingTo: url)
    try handle.seekToEnd()
    try handle.write(contentsOf: Data(#"{"seq":1"#.utf8))
    try handle.close()
    let answered = await steps.answer(call(), in: "r1")
    XCTAssertEqual(
      (answered?["result"] as? [String: Any])?["content"] as? String, DeskRunTable.Refusal.unwritable.message)
    XCTAssertEqual(runs.value, 0)
  }

  static func png() throws -> Data {
    let context = try XCTUnwrap(
      CGContext(
        data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    let image = try XCTUnwrap(context.makeImage())
    let data = NSMutableData()
    let destination = try XCTUnwrap(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, nil)
    XCTAssertTrue(CGImageDestinationFinalize(destination))
    return data as Data
  }
}

private final class Counter: @unchecked Sendable {
  private let lock = NSLock()
  private var count = 0

  func add() { lock.withLock { count += 1 } }
  func set(_ value: Int) { lock.withLock { count = value } }
  var value: Int { lock.withLock { count } }
}

/// The tool goes with a quick request, and a call in its run is answered on the run's signal.
@MainActor
final class DeskQuickAskTests: XCTestCase {
  func testACallInTheRunIsAnsweredThroughAMATEDesk() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: "DeskQuickAskTests-\(UUID().uuidString)")
    addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
    let server = NativeRouteProtocol.Server()
    try server.client().saveSession("mac-session")
    server.reply("GET /me", #"{"user":"alice","displayName":"Alice Example"}"#)
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("POST /api/runs/r1/signal", #"{"accepted":true}"#)
    server.reply(
      "GET /api/runs/r1/events",
      [
        #"{"type":"TOOL_CALL_START","toolCallId":"c1","toolCallName":"ui__mac_desk_read","args":{"client":true,"args":{"app":"com.apple.iWork.Numbers","step":"look"}}}"#,
        #"{"type":"CUSTOM","name":"run","value":{"status":"done","partial":"Hi","result":{"status":"ok","reply":"Hi"}}}"#,
        #"{"type":"RUN_FINISHED","runId":"r1"}"#,
      ].map { "data: \($0)\n\n" }.joined())
    let account = MacAccount(baseURL: URL(string: "https://\(server.host)")!, configuration: server.configuration)
    addTeardownBlock { await account.signOut() }
    let quickAsk = QuickAsk(account: account, configuration: server.configuration)
    quickAsk.desk = DeskSteps(
      link: DeskLinkClient { readyStatus() }, journal: try DeskJournal(url: folder.appending(path: "steps.jsonl")),
      runStep: { _ in DeskRunResult(outcome: .done, message: "", appName: "Numbers", tree: "[1] Row") })
    quickAsk.draft = "What is in my budget?"
    await quickAsk.send()
    await quickAsk.streamTask?.value

    let turn = try XCTUnwrap(server.calls(to: "POST /api/turn").first?.json)
    let tools = try XCTUnwrap(turn["clientTools"] as? [[String: Any]])
    XCTAssertEqual(tools.map { $0["name"] as? String }, [DeskTool.name])
    for _ in 0..<50 where server.calls(to: "POST /api/runs/r1/signal").isEmpty {
      try await Task.sleep(for: .milliseconds(100))
    }
    let signal = try XCTUnwrap(server.calls(to: "POST /api/runs/r1/signal").first?.json)
    XCTAssertEqual(signal["kind"] as? String, "client_result")
    XCTAssertEqual(signal["callId"] as? String, "c1")
    XCTAssertEqual((signal["result"] as? [String: Any])?["content"] as? String, "Numbers\n[1] Row")
  }

  /// A request AMATE merged into a run already going is not this Mac's run, so nothing in it runs here.
  func testNothingRunsInARequestMergedIntoAnotherRun() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: "DeskQuickAskTests-\(UUID().uuidString)")
    addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
    let server = NativeRouteProtocol.Server()
    try server.client().saveSession("mac-session")
    server.reply("GET /me", #"{"user":"alice","displayName":"Alice Example"}"#)
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1","steered":true}"#)
    server.reply("POST /api/runs/r1/signal", #"{"accepted":true}"#)
    server.reply(
      "GET /api/runs/r1/events",
      [
        #"{"type":"TOOL_CALL_START","toolCallId":"c1","toolCallName":"ui__mac_desk_read","args":{"client":true,"args":{"app":"com.apple.iWork.Numbers","step":"look"}}}"#,
        #"{"type":"RUN_FINISHED","runId":"r1"}"#,
      ].map { "data: \($0)\n\n" }.joined())
    let account = MacAccount(baseURL: URL(string: "https://\(server.host)")!, configuration: server.configuration)
    addTeardownBlock { await account.signOut() }
    let quickAsk = QuickAsk(account: account, configuration: server.configuration)
    let runs = Counter()
    quickAsk.desk = DeskSteps(
      link: DeskLinkClient { readyStatus() }, journal: try DeskJournal(url: folder.appending(path: "steps.jsonl")),
      runStep: { _ in
        runs.add()
        return DeskRunResult(outcome: .done, message: "", appName: "Numbers", tree: "[1] Row")
      })
    quickAsk.draft = "What is in my budget?"
    await quickAsk.send()
    await quickAsk.streamTask?.value
    // A call that ran would show within 5 seconds; a slow CI must not pass the check by looking too soon.
    for _ in 0..<50 where runs.value == 0 && server.calls(to: "POST /api/runs/r1/signal").isEmpty {
      try await Task.sleep(for: .milliseconds(100))
    }
    XCTAssertEqual(runs.value, 0)
    XCTAssertTrue(server.calls(to: "POST /api/runs/r1/signal").isEmpty)
  }
}
