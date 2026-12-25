import XCTest

@testable import AmateDesk

/// Runs steps against a stand-in for `desk serve`: a shell script that answers each line.
final class DeskRunnerTests: XCTestCase {
  private var folder: URL!

  override func setUpWithError() throws {
    folder = FileManager.default.temporaryDirectory.appending(path: "DeskRunnerTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  }

  override func tearDownWithError() throws {
    try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.appending(path: "locked").path)
    try? FileManager.default.removeItem(at: folder)
  }

  /// Answers every line with a look at `bundleID` whose tree has a row (1) and a button (2).
  private func answeringDesk(bundleID: String = "com.apple.iWork.Numbers") throws -> URL {
    try script(
      #"""
      while IFS= read -r line; do
        id=$(printf '%s' "$line" | sed 's/.*"id":\([0-9]*\).*/\1/')
        printf '{"id":%s,"reply":{"type":"observation","app":"Numbers","bundle_id":"\#(bundleID)","pid":1,"window":"Budget","window_id":1,"frame":{"x":0,"y":0,"w":1,"h":1},"elements":2,"truncated":false,"diffed":false,"tree":"[1] Row\\n[2] Button \\"Delete\\"","removed":[]}}\n' "$id"
      done
      """#)
  }

  /// Answers the first line with a look and ends.
  private func onceDesk() throws -> URL {
    try script(
      #"""
      IFS= read -r line
      id=$(printf '%s' "$line" | sed 's/.*"id":\([0-9]*\).*/\1/')
      printf '{"id":%s,"reply":{"type":"observation","app":"Numbers","bundle_id":"com.apple.iWork.Numbers","pid":1,"window":"Budget","window_id":1,"frame":{"x":0,"y":0,"w":1,"h":1},"elements":1,"truncated":false,"diffed":false,"tree":"[1] Row","removed":[]}}\n' "$id"
      """#)
  }

  /// Answers every line with a look carrying another request's id.
  private func wrongIDDesk() throws -> URL {
    try script(
      #"""
      while IFS= read -r line; do
        printf '{"id":999,"reply":{"type":"observation","app":"Numbers","bundle_id":"com.apple.iWork.Numbers","pid":1,"window":"Budget","window_id":1,"frame":{"x":0,"y":0,"w":1,"h":1},"elements":1,"truncated":false,"diffed":false,"tree":"[1] Row","removed":[]}}\n'
      done
      """#)
  }

  /// Reads and never answers. No child process, so ending the script closes its output at once.
  private func silentDesk() throws -> URL {
    try script("while IFS= read -r line; do :; done")
  }

  /// Answers each line with a look `seconds` later. It waits with the shell's own `read`, not `sleep`,
  /// so no child process keeps its output open once it is stopped.
  private func slowDesk(seconds: Int = 1) throws -> URL {
    try script(
      #"""
      while IFS= read -r line; do
        id=$(printf '%s' "$line" | sed 's/.*"id":\([0-9]*\).*/\1/')
        IFS= read -t \#(seconds) -r _
        printf '{"id":%s,"reply":{"type":"observation","app":"Numbers","bundle_id":"com.apple.iWork.Numbers","pid":1,"window":"Budget","window_id":1,"frame":{"x":0,"y":0,"w":1,"h":1},"elements":1,"truncated":false,"diffed":false,"tree":"[1] Row","removed":[]}}\n' "$id"
      done
      """#)
  }

  private func script(_ body: String) throws -> URL {
    let url = folder.appending(path: "desk")
    try Data("#!/bin/sh\n\(body)\n".utf8).write(to: url)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
    return url
  }

  private func runner(
    desk: URL, locked: Bool = false, settingsURL: URL? = nil, longestStep: TimeInterval = 30,
    onPause: @escaping @Sendable () -> Void = {}, beforeWrite: @escaping @Sendable () -> Void = {}
  ) throws -> (DeskRunner, URL) {
    let settingsURL = settingsURL ?? folder.appending(path: "settings.json")
    var settings = DeskSettings()
    try settings.apps.add(.init(name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: folder.path))
    try settings.save(to: settingsURL)
    let runner = DeskRunner(
      desk: desk, settingsURL: settingsURL, isLocked: { locked }, bundleID: { _ in "com.apple.iWork.Numbers" },
      isRunning: { _, _ in true }, longestStep: longestStep, onPause: onPause, beforeWrite: beforeWrite)
    return (runner, settingsURL)
  }

  private func request(_ step: DeskReadRequest.Step, element: Int? = nil, seconds: TimeInterval = 20) -> DeskReadRequest {
    DeskReadRequest(
      app: "com.apple.iWork.Numbers", step: step, element: element, direction: nil, screenshot: false,
      deadline: Date(timeIntervalSinceNow: seconds))
  }

  func testALookReturnsTheTreeAndOnlyItsRowsCanBeChosen() async throws {
    let (runner, _) = try runner(desk: try answeringDesk())
    let look = await runner.run(request(.look))
    XCTAssertEqual(look.outcome, .done, look.message)
    XCTAssertEqual(look.appName, "Numbers")
    XCTAssertEqual(look.tree, "[1] Row\n[2] Button \"Delete\"")
    let row = await runner.run(request(.choose, element: 1))
    XCTAssertEqual(row.outcome, .done, row.message)
    let button = await runner.run(request(.choose, element: 2))
    XCTAssertEqual(button.outcome, .refused)
  }

  func testTheIndicatorIsToldWhichAppIsReadAndWhenItEnds() async throws {
    let seen = Seen()
    let settingsURL = folder.appending(path: "settings.json")
    var settings = DeskSettings()
    try settings.apps.add(.init(name: "Numbers", bundleID: "com.apple.iWork.Numbers", path: folder.path))
    try settings.save(to: settingsURL)
    let runner = DeskRunner(
      desk: try answeringDesk(), settingsURL: settingsURL, isLocked: { false },
      bundleID: { _ in "com.apple.iWork.Numbers" }, isRunning: { _, _ in true }, onActivity: { seen.add($0) })
    _ = await runner.run(request(.look))
    XCTAssertEqual(seen.names, ["Numbers", nil])
  }

  /// The menu offers Resume only because the runner says a stop paused it.
  func testAStopTellsThatItPaused() async throws {
    let seen = Seen()
    let runner = DeskRunner(settingsURL: folder.appending(path: "settings.json"), onPause: { seen.add("paused") })
    await runner.stop()
    XCTAssertEqual(seen.names, ["paused"])
  }

  /// Another writer (AMATE Desk's window, or a copy opened from Finder) holds the lock: the stop waits,
  /// then reads what that writer saved instead of writing over it.
  func testAStopWaitsForAnotherWriterAndKeepsItsChange() async throws {
    let (runner, settingsURL) = try runner(desk: try answeringDesk())
    let lock = open(settingsURL.path + ".lock", O_RDWR | O_CREAT, 0o600)
    XCTAssertGreaterThanOrEqual(lock, 0)
    XCTAssertEqual(flock(lock, LOCK_EX), 0)
    let stop = Task { await runner.stop() }
    try await Task.sleep(for: .milliseconds(300))
    XCTAssertFalse(DeskSettings.load(from: settingsURL).paused)
    var other = DeskSettings.load(from: settingsURL)
    other.apps.remove(bundleID: "com.apple.iWork.Numbers")
    try other.save(to: settingsURL)
    close(lock)
    await stop.value
    let saved = DeskSettings.load(from: settingsURL)
    XCTAssertTrue(saved.paused)
    XCTAssertEqual(saved.apps.entries, [])
  }

  /// Another process holding the lock and never letting go must not keep the stop key from working: the
  /// step ends and the menu is told before the stop waits to write the file.
  func testAStopEndsTheStepBeforeItWaitsForTheLock() async throws {
    let seen = Seen()
    let (_, settingsURL) = try runner(desk: try silentDesk())
    let runner = DeskRunner(
      desk: try silentDesk(), settingsURL: settingsURL, isLocked: { false }, bundleID: { _ in "com.apple.iWork.Numbers" },
      isRunning: { _, _ in true }, onActivity: { seen.add($0) }, onPause: { seen.add("paused") })
    let look = request(.look)
    let step = Task { await runner.run(look) }
    try await Task.sleep(for: .milliseconds(300))
    let lock = open(settingsURL.path + ".lock", O_RDWR | O_CREAT, 0o600)
    XCTAssertGreaterThanOrEqual(lock, 0)
    XCTAssertEqual(flock(lock, LOCK_EX), 0)
    let stop = Task { await runner.stop() }
    try await waitForTheStepToEnd(seen)
    // The step has ended, not merely been told to, while the lock is still held.
    XCTAssertEqual(seen.names, ["Numbers", "paused", nil])
    XCTAssertFalse(DeskSettings.load(from: settingsURL).paused)
    close(lock)
    await stop.value
    let result = await step.value
    XCTAssertEqual(result.outcome, .stopped)
    XCTAssertTrue(DeskSettings.load(from: settingsURL).paused)
  }

  /// The window's change waits for another process's lock. A stop must not queue behind it: otherwise
  /// desk's answer would get in first when the lock goes and the step would come back done.
  func testAStopIsNotHeldUpByAChangeWaitingForTheLock() async throws {
    let seen = Seen()
    let (_, settingsURL) = try runner(desk: try silentDesk())
    let runner = DeskRunner(
      desk: try slowDesk(seconds: 3), settingsURL: settingsURL, isLocked: { false },
      bundleID: { _ in "com.apple.iWork.Numbers" }, isRunning: { _, _ in true }, onActivity: { seen.add($0) },
      onPause: { seen.add("paused") })
    let look = request(.look)
    let step = Task { await runner.run(look) }
    try await Task.sleep(for: .milliseconds(300))
    let lock = open(settingsURL.path + ".lock", O_RDWR | O_CREAT, 0o600)
    XCTAssertGreaterThanOrEqual(lock, 0)
    XCTAssertEqual(flock(lock, LOCK_EX), 0)
    let change = Task { try await runner.updateSettings { $0.apps.remove(bundleID: "com.apple.iWork.Numbers") } }
    try await Task.sleep(for: .milliseconds(300))
    let stop = Task { await runner.stop() }
    try await waitForTheStepToEnd(seen)
    XCTAssertEqual(seen.names, ["Numbers", "paused", nil])
    let result = await step.value
    XCTAssertEqual(result.outcome, .stopped)
    close(lock)
    _ = try await change.value
    await stop.value
    let saved = DeskSettings.load(from: settingsURL)
    XCTAssertTrue(saved.paused)
    XCTAssertEqual(saved.apps.entries, [])
  }

  /// A stop while a resume's write is held is written after it, so the file and the runner stay paused.
  func testAStopDuringAResumeKeepsThePause() async throws {
    let gate = WriteGate()
    let stopped = XCTestExpectation(description: "both stops paused")
    stopped.expectedFulfillmentCount = 2
    let (runner, settingsURL) = try runner(
      desk: try answeringDesk(), onPause: { stopped.fulfill() }, beforeWrite: gate.pass)
    await runner.stop()
    gate.arm()
    let resume = Task { try await runner.resume() }
    await fulfillment(of: [gate.held], timeout: 5)
    let stop = Task { await runner.stop() }
    await fulfillment(of: [stopped], timeout: 5)
    gate.open()
    _ = try await resume.value
    await stop.value
    let held = await runner.paused
    XCTAssertTrue(held)
    XCTAssertTrue(DeskSettings.load(from: settingsURL).paused)
    let next = await runner.run(request(.look))
    XCTAssertEqual(next.message, ReadPlan.Refusal.paused.message)
  }

  /// Waits up to 5 seconds for the indicator to be told the step ended.
  private func waitForTheStepToEnd(_ seen: Seen) async throws {
    for _ in 0..<50 where !seen.names.contains(nil) {
      try await Task.sleep(for: .milliseconds(100))
    }
  }

  func testNothingIsChosenBeforeALook() async throws {
    let (runner, _) = try runner(desk: try answeringDesk())
    let result = await runner.run(request(.choose, element: 1))
    XCTAssertEqual(result.outcome, .refused)
  }

  func testAnotherAppAnsweringShowsNothing() async throws {
    let (runner, _) = try runner(desk: try answeringDesk(bundleID: "com.example.other"))
    let result = await runner.run(request(.look))
    XCTAssertEqual(result.outcome, .failed)
    XCTAssertNil(result.tree)
    let choice = await runner.run(request(.choose, element: 1))
    XCTAssertEqual(choice.outcome, .refused)
  }

  func testNothingRunsWhileTheScreenIsLocked() async throws {
    let (runner, _) = try runner(desk: try answeringDesk(), locked: true)
    let result = await runner.run(request(.look))
    XCTAssertEqual(result.outcome, .refused)
    XCTAssertEqual(result.message, ReadPlan.Refusal.locked.message)
  }

  func testStoppingEndsTheStepAndPausesUntilResumed() async throws {
    let (runner, settingsURL) = try runner(desk: try silentDesk())
    let look = request(.look)
    let step = Task { await runner.run(look) }
    try await Task.sleep(for: .milliseconds(500))
    await runner.stop()
    let result = await step.value
    XCTAssertEqual(result.outcome, .stopped)
    XCTAssertTrue(DeskSettings.load(from: settingsURL).paused)
    let next = await runner.run(request(.look))
    XCTAssertEqual(next.outcome, .refused)
    XCTAssertEqual(next.message, ReadPlan.Refusal.paused.message)
  }

  func testAStepThatRunsOutOfTimeIsStopped() async throws {
    let (runner, settingsURL) = try runner(desk: try silentDesk())
    let result = await runner.run(request(.look, seconds: 1))
    XCTAssertEqual(result.outcome, .timedOut)
    XCTAssertFalse(DeskSettings.load(from: settingsURL).paused)
  }

  func testOneStepAtATime() async throws {
    let (runner, _) = try runner(desk: try silentDesk())
    let look = request(.look, seconds: 3)
    let first = Task { await runner.run(look) }
    try await Task.sleep(for: .milliseconds(500))
    let second = await runner.run(request(.look))
    XCTAssertEqual(second.outcome, .refused)
    _ = await first.value
  }

  func testTheLinkPassesAStepAndRefusesWhatItCannotRead() async throws {
    let (runner, _) = try runner(desk: try answeringDesk())
    let export = DeskLinkExport(runner: runner) { DeskStatus(linkVersion: DeskLink.version, appVersion: "", runsInBackground: true) }
    let good = try JSONEncoder().encode(request(.look))
    for (data, outcome) in [(good, DeskRunResult.Outcome.done), (Data(#"{"app":"x","step":"type"}"#.utf8), .refused)] {
      let reply = await withCheckedContinuation { continuation in
        export.run(data) { continuation.resume(returning: $0) }
      }
      XCTAssertEqual(try JSONDecoder().decode(DeskRunResult.self, from: reply).outcome, outcome)
    }
  }

  /// By default no step runs longer than 30 seconds, whatever deadline the request asks for.
  func testAStepRunsAtMostThirtySecondsByDefault() async {
    let longest = await DeskRunner().longestStep
    XCTAssertEqual(longest, 30)
  }

  func testAFarDeadlineIsCutToTheLongestStep() {
    let now = Date()
    let far = DeskReadRequest(
      app: "com.apple.iWork.Numbers", step: .look, deadline: now.addingTimeInterval(3600))
    XCTAssertEqual(DeskRunner.deadline(for: far, now: now, longest: 30), now.addingTimeInterval(30))
    let near = DeskReadRequest(app: "com.apple.iWork.Numbers", step: .look, deadline: now.addingTimeInterval(5))
    XCTAssertEqual(DeskRunner.deadline(for: near, now: now, longest: 30), now.addingTimeInterval(5))
  }

  /// Without the longest step the step would run its whole 10 seconds.
  func testAStepWithAFarDeadlineStillRunsOutOfTime() async throws {
    let (runner, _) = try runner(desk: try silentDesk(), longestStep: 1)
    let started = Date()
    let result = await runner.run(request(.look, seconds: 10))
    XCTAssertEqual(result.outcome, .timedOut)
    XCTAssertLessThan(Date().timeIntervalSince(started), 5)
  }

  /// AMATE closed the connection the step came on: the step stops, but a step from another connection does not.
  func testAStepStopsWhenTheConnectionThatSentItCloses() async throws {
    let (runner, settingsURL) = try runner(desk: try silentDesk())
    let sender = UUID()
    let look = request(.look)
    let step = Task { await runner.run(look, sender: sender) }
    try await Task.sleep(for: .milliseconds(500))
    await runner.senderGone(UUID())
    await runner.senderGone(sender)
    let result = await step.value
    XCTAssertEqual(result.outcome, .stopped)
    XCTAssertFalse(DeskSettings.load(from: settingsURL).paused)
  }

  /// Another connection closing (an earlier AMATE that quit, say) leaves this step running.
  func testAStepGoesOnWhenAnotherConnectionCloses() async throws {
    let (runner, _) = try runner(desk: try slowDesk())
    let look = request(.look)
    let step = Task { await runner.run(look, sender: UUID()) }
    try await Task.sleep(for: .milliseconds(300))
    await runner.senderGone(UUID())
    let result = await step.value
    XCTAssertEqual(result.outcome, .done, result.message)
  }

  func testAStopHoldsEvenWhenThePauseCannotBeSaved() async throws {
    let locked = folder.appending(path: "locked")
    try FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true)
    let (runner, settingsURL) = try runner(desk: try answeringDesk(), settingsURL: locked.appending(path: "settings.json"))
    try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: locked.path)
    await runner.stop()
    XCTAssertFalse(DeskSettings.load(from: settingsURL).paused)
    let notSaved = await runner.pauseNotSaved
    XCTAssertTrue(notSaved)
    let next = await runner.run(request(.look))
    XCTAssertEqual(next.outcome, .refused)
    XCTAssertEqual(next.message, ReadPlan.Refusal.paused.message)
    do {
      try await runner.resume()
      XCTFail("resumed although the file could not be written")
    } catch {}
    let stillPaused = await runner.paused
    XCTAssertTrue(stillPaused)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path)
    try await runner.resume()
    let resumed = await runner.run(request(.look))
    XCTAssertEqual(resumed.outcome, .done, resumed.message)
  }

  /// A desk that ended is started again rather than written to.
  func testADeskThatEndedIsStartedAgain() async throws {
    let (runner, _) = try runner(desk: try onceDesk())
    let first = await runner.run(request(.look))
    XCTAssertEqual(first.outcome, .done, first.message)
    try await Task.sleep(for: .milliseconds(500))
    let second = await runner.run(request(.look))
    XCTAssertEqual(second.outcome, .done, second.message)
  }

  func testAReplyForAnotherStepIsNotTaken() async throws {
    let (runner, _) = try runner(desk: try wrongIDDesk())
    let look = await runner.run(request(.look))
    XCTAssertEqual(look.outcome, .failed)
    XCTAssertNil(look.tree)
    let choice = await runner.run(request(.choose, element: 1))
    XCTAssertEqual(choice.outcome, .refused)
  }
}

private final class Seen: @unchecked Sendable {
  private let lock = NSLock()
  private var all: [String?] = []

  func add(_ name: String?) {
    lock.withLock { all.append(name) }
  }

  var names: [String?] { lock.withLock { all } }
}

/// Holds the next write of the settings file once armed, until opened, so a test can act while it is held.
final class WriteGate: @unchecked Sendable {
  let held = XCTestExpectation(description: "a write is held")
  private let lock = NSLock()
  private var armed = false
  private let release = DispatchSemaphore(value: 0)

  func arm() {
    lock.withLock { armed = true }
  }

  func open() {
    release.signal()
  }

  /// DeskRunner's beforeWrite.
  func pass() {
    let hold = lock.withLock {
      defer { armed = false }
      return armed
    }
    guard hold else { return }
    held.fulfill()
    release.wait()
  }
}
