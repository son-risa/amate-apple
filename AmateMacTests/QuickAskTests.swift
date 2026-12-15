import AppKit
import Carbon.HIToolbox
import SwiftUI
import XCTest

@testable import Amate

/// A quick request is sent as a new conversation and its reply is read from the run's events.
@MainActor
final class QuickAskTests: XCTestCase {
  private func makeQuickAsk(_ server: NativeRouteProtocol.Server) throws -> QuickAsk {
    try server.client().saveSession("mac-session")
    server.reply("GET /me", #"{"user":"alice","displayName":"Alice Example"}"#)
    let account = MacAccount(baseURL: URL(string: "https://\(server.host)")!, configuration: server.configuration)
    addTeardownBlock { await account.signOut() }
    return QuickAsk(account: account, configuration: server.configuration)
  }

  private static func events(_ events: String...) -> String {
    events.map { "data: \($0)\n\n" }.joined()
  }

  private static let finished = events(
    #"{"type":"CUSTOM","name":"run","value":{"status":"done","partial":"Hi","result":{"status":"ok","reply":"Hi there"}}}"#,
    #"{"type":"RUN_FINISHED","runId":"r1"}"#)

  private func ask(_ quickAsk: QuickAsk, _ text: String) async {
    quickAsk.draft = text
    await quickAsk.send()
    await quickAsk.streamTask?.value
  }

  func testANewRequestStartsAConversationOfItsOwn() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "  What is on today?  ")
    let body = try XCTUnwrap(server.calls(to: "POST /api/turn").first?.json)
    let threadRef = try XCTUnwrap(body["threadRef"] as? String)
    XCTAssertNotNil(threadRef.wholeMatch(of: #/web:alice:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/#))
    XCTAssertEqual(body["scopeId"] as? String, "personal:alice")
    XCTAssertEqual(body["text"] as? String, "What is on today?")
    XCTAssertEqual(body["midTurn"] as? String, "queue")
    XCTAssertFalse((body["idempotencyKey"] as? String ?? "").isEmpty)
    XCTAssertNil(body["fireAndForget"])
    XCTAssertNil(body["clientTools"])
  }

  func testAFollowUpStaysInTheSameConversationUntilStartingOver() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "First")
    await ask(quickAsk, "Second")
    quickAsk.startOver()
    await ask(quickAsk, "Third")
    let bodies = server.calls(to: "POST /api/turn").map(\.json)
    XCTAssertEqual(bodies.count, 3)
    XCTAssertEqual(bodies[0]["threadRef"] as? String, bodies[1]["threadRef"] as? String)
    XCTAssertNotEqual(bodies[1]["threadRef"] as? String, bodies[2]["threadRef"] as? String)
    XCTAssertNotEqual(bodies[0]["idempotencyKey"] as? String, bodies[1]["idempotencyKey"] as? String)
    XCTAssertEqual(quickAsk.asked, ["Third"])
  }

  func testTheReplyStreamsUntilTheRunFinishes() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply(
      "GET /api/runs/r1/events",
      Self.events(
        #"{"type":"CUSTOM","name":"run","value":{"status":"running","partial":"Hel"}}"#,
        #"{"type":"CUSTOM","name":"delta","value":{"offset":3,"delta":"lo","startOffset":0}}"#,
        #"{"type":"CUSTOM","name":"run","value":{"status":"done","partial":"Hello","result":{"status":"ok","reply":"Hello."}}}"#,
        #"{"type":"RUN_FINISHED","runId":"r1"}"#,
        #"{"type":"CUSTOM","name":"delta","value":{"offset":6,"delta":" ignored","startOffset":0}}"#))
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Say hello")
    XCTAssertEqual(quickAsk.reply.text, "Hello.")
    XCTAssertEqual(quickAsk.reply.end, .replied)
    XCTAssertEqual(quickAsk.phase, .ended)
    XCTAssertNil(quickAsk.failure)
    XCTAssertEqual(
      server.calls(to: "GET /api/runs/r1/events").first?.headers["Accept"], "text/event-stream")
  }

  func testOnlyAReplyThatHasStoppedComingCanBeCopied() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    let quickAsk = try makeQuickAsk(server)
    XCTAssertNil(quickAsk.finishedReply)
    quickAsk.draft = "Hello"
    await quickAsk.send()
    XCTAssertEqual(quickAsk.phase, .streaming)
    XCTAssertNil(quickAsk.finishedReply)
    await quickAsk.streamTask?.value
    XCTAssertEqual(quickAsk.finishedReply, "Hi there")
    quickAsk.startOver()
    XCTAssertNil(quickAsk.finishedReply)
  }

  func testAReplyStillComingOrWithoutTextIsNotCopyable() throws {
    var partial = RunReply()
    _ = partial.apply(try event(#"{"type":"CUSTOM","name":"run","value":{"status":"running","partial":"So far"}}"#))
    XCTAssertNil(QuickAsk.copyable(phase: .streaming, reply: partial))
    XCTAssertNil(QuickAsk.copyable(phase: .sending, reply: partial))
    XCTAssertEqual(QuickAsk.copyable(phase: .ended, reply: partial), "So far")
    XCTAssertNil(QuickAsk.copyable(phase: .ended, reply: .approvalNeeded()))
  }

  func testCopyTakesTheReplyAsThePanelShowsIt() {
    XCTAssertEqual(
      QuickAskView.plainText("**Total** is [here](https://example.com) and `x`.\n\n| a \\| b |"),
      "Total is here and x.\n\n| a | b |")
  }

  func testCopyingReplacesThePasteboardWithPlainText() {
    let pasteboard = NSPasteboard.withUniqueName()
    defer { pasteboard.releaseGlobally() }
    pasteboard.setData(Data([0x89, 0x50, 0x4e, 0x47]), forType: .png)
    QuickAskView.write("A\tB\n1\t2", to: pasteboard)
    XCTAssertEqual(pasteboard.string(forType: .string), "A\tB\n1\t2")
    XCTAssertNil(pasteboard.data(forType: .png))
  }

  func testDeltasExtendThePartialReplyWithoutRepeatingOverlaps() {
    var reply = RunReply()
    func event(_ json: String) -> RunEvent { try! JSONDecoder().decode(RunEvent.self, from: Data(json.utf8)) }
    XCTAssertFalse(reply.apply(event(#"{"type":"CUSTOM","name":"run","value":{"status":"running","partial":"Hel"}}"#)))
    XCTAssertFalse(reply.apply(event(#"{"type":"CUSTOM","name":"delta","value":{"offset":3,"delta":"lo"}}"#)))
    XCTAssertFalse(reply.apply(event(#"{"type":"CUSTOM","name":"delta","value":{"offset":4,"delta":"o, 世界"}}"#)))
    XCTAssertFalse(reply.apply(event(#"{"type":"CUSTOM","name":"delta","value":{"offset":20,"delta":"gap"}}"#)))
    XCTAssertEqual(reply.text, "Hello, 世界")
    XCTAssertNil(reply.end)
  }

  private func event(_ json: String) throws -> RunEvent {
    try JSONDecoder().decode(RunEvent.self, from: Data(json.utf8))
  }

  func testOffsetsCountSurrogatePairsAsTwo() throws {
    var reply = RunReply()
    _ = reply.apply(try event(#"{"type":"CUSTOM","name":"run","value":{"status":"running","partial":"😀"}}"#))
    _ = reply.apply(try event(#"{"type":"CUSTOM","name":"delta","value":{"offset":2,"delta":"ok"}}"#))
    _ = reply.apply(try event(#"{"type":"CUSTOM","name":"delta","value":{"offset":3,"delta":"k!"}}"#))
    XCTAssertEqual(reply.text, "😀ok!")
  }

  func testFailedAndRefusedRunsShowTheReason() throws {
    for status in ["failed", "refused"] {
      var reply = RunReply()
      XCTAssertTrue(
        reply.apply(
          try event(
            #"{"type":"CUSTOM","name":"run","value":{"status":"done","result":{"status":"\#(status)","reason":"No access"}}}"#
          )))
      XCTAssertEqual(reply.end, .failed("No access"), status)
    }
    var bare = RunReply()
    XCTAssertTrue(bare.apply(try event(#"{"type":"CUSTOM","name":"run","value":{"status":"failed"}}"#)))
    XCTAssertEqual(bare.end, .failed("AMATE could not finish this request."))
  }

  func testAStoppedRunKeepsThePartialReply() throws {
    var reply = RunReply()
    XCTAssertTrue(
      reply.apply(
        try event(
          #"{"type":"CUSTOM","name":"run","value":{"status":"done","partial":"So far","result":{"status":"ok","reply":"ignored","stopped":true}}}"#
        )))
    XCTAssertEqual(reply.text, "So far")
    XCTAssertEqual(reply.end, .stopped)
  }

  func testAnApprovalAskedMidStreamEndsTheReply() throws {
    var reply = RunReply()
    _ = reply.apply(try event(#"{"type":"CUSTOM","name":"run","value":{"status":"running","partial":"Drafting"}}"#))
    XCTAssertTrue(
      reply.apply(
        try event(#"{"type":"CUSTOM","name":"run","value":{"status":"done","result":{"status":"pending_approval"}}}"#)))
    XCTAssertEqual(reply.end, .needsApproval)
  }

  func testReplyLinksKeepOnlyHTTPS() throws {
    let styled = try XCTUnwrap(
      QuickAskView.markdown("[a](https://example.com) [b](javascript:alert(1)) [c](file:///etc/hosts) [d](http://example.com)"))
    let links = styled.runs.compactMap { $0.link }
    XCTAssertEqual(links, [URL(string: "https://example.com")!])
  }

  func testARequestMergedIntoARunningOneIsShownAsAnError() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1","steered":true}"#)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Hello")
    XCTAssertNotNil(quickAsk.failure)
    XCTAssertNil(quickAsk.runID)
    XCTAssertEqual(quickAsk.draft, "Hello")
    XCTAssertTrue(server.calls(to: "GET /api/runs/r1/events").isEmpty)
  }

  func testAPendingApprovalPointsToTheBrowser() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"pending_approval","reason":"Waiting on approval"}"#)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Send the mail")
    XCTAssertEqual(quickAsk.reply.end, .needsApproval)
    XCTAssertEqual(quickAsk.phase, .ended)
    XCTAssertNotNil(quickAsk.thread)
  }

  func testAnUnauthorizedStreamSignsOut() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", status: 401, "{}")
    let quickAsk = try makeQuickAsk(server)
    let signedOut = Count()
    quickAsk.onSignedOut = { signedOut.value += 1 }
    await ask(quickAsk, "Hello")
    XCTAssertEqual(quickAsk.account.status, .signedOut)
    XCTAssertFalse(quickAsk.account.client.hasSession)
    XCTAssertEqual(signedOut.value, 1)
    XCTAssertEqual(quickAsk.asked, [])
    XCTAssertNil(quickAsk.thread)
  }

  func testStopSendsAnAbortSignalForTheRun() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("POST /api/runs/r1/signal", #"{"ok":true}"#)
    server.hold("GET /api/runs/r1/events")
    let quickAsk = try makeQuickAsk(server)
    quickAsk.draft = "A long task"
    await quickAsk.send()
    XCTAssertEqual(quickAsk.phase, .streaming)
    await quickAsk.stop()
    let signal = try XCTUnwrap(server.calls(to: "POST /api/runs/r1/signal").first)
    XCTAssertEqual(signal.json["kind"] as? String, "abort")
    XCTAssertNil(quickAsk.failure)
    quickAsk.startOver()
  }

  func testOpenInBrowserFindsTheConversationInTheList() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Hello")
    let threadRef = try XCTUnwrap(quickAsk.thread?.threadRef)
    server.reply("GET /api/sessions/row", #"{"session":{"id":"s/1"}}"#)
    let url = await quickAsk.browserURL()
    XCTAssertEqual(url.absoluteString, "https://\(server.host)/s/s%2F1")
    XCTAssertEqual(server.calls(to: "GET /api/sessions/row").first?.parameters["threadRef"], threadRef)
  }

  func testOpenInBrowserFallsBackToTheStartPageForAnUnlistedConversation() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    server.reply("GET /api/sessions/row", status: 404, #"{"error":"not_found"}"#)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Hello")
    let url = await quickAsk.browserURL()
    XCTAssertEqual(url.absoluteString, "https://\(server.host)")
    XCTAssertNil(quickAsk.failure)
  }

  func testStartingOverWhileSendingDropsTheLateAnswer() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    server.hold("POST /api/turn")
    let quickAsk = try makeQuickAsk(server)
    quickAsk.draft = "Earlier"
    let sending = Task { await quickAsk.send() }
    try await waitUntil { server.isHeld("POST /api/turn") }
    quickAsk.startOver()
    server.release("POST /api/turn")
    await sending.value
    XCTAssertEqual(quickAsk.asked, [])
    XCTAssertEqual(quickAsk.draft, "")
    XCTAssertNil(quickAsk.runID)
    XCTAssertNil(quickAsk.streamTask)
    XCTAssertEqual(quickAsk.phase, .idle)
  }

  func testTextTypedWhileSendingStaysInTheField() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    server.hold("POST /api/turn")
    let quickAsk = try makeQuickAsk(server)
    quickAsk.draft = "First"
    let sending = Task { await quickAsk.send() }
    try await waitUntil { server.isHeld("POST /api/turn") }
    quickAsk.draft = "Next"
    server.release("POST /api/turn")
    await sending.value
    await quickAsk.streamTask?.value
    XCTAssertEqual(quickAsk.asked, ["First"])
    XCTAssertEqual(quickAsk.draft, "Next")
  }

  func testStoppingReadingCancelsTheStream() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.hold("GET /api/runs/r1/events")
    let quickAsk = try makeQuickAsk(server)
    quickAsk.draft = "A long task"
    await quickAsk.send()
    let task = try XCTUnwrap(quickAsk.streamTask)
    quickAsk.stopReading()
    await task.value
    XCTAssertEqual(quickAsk.phase, .ended)
    XCTAssertNil(quickAsk.streamTask)
    XCTAssertNil(quickAsk.failure)
    XCTAssertTrue(server.calls(to: "POST /api/runs/r1/signal").isEmpty)
  }

  func testAFailedNameLookupShowsTheErrorAndSendsNothing() async throws {
    let server = NativeRouteProtocol.Server()
    let quickAsk = try makeQuickAsk(server)
    server.reply("GET /me", status: 500, #"{"message":"Workspace is restarting"}"#)
    await ask(quickAsk, "Hello")
    XCTAssertEqual(quickAsk.failure, "Workspace is restarting")
    XCTAssertEqual(quickAsk.draft, "Hello")
    XCTAssertTrue(server.calls(to: "POST /api/turn").isEmpty)
  }

  func testSigningOutForgetsTheConversation() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply("GET /api/runs/r1/events", Self.finished)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Hello")
    XCTAssertNotNil(quickAsk.thread)
    quickAsk.account.signOut()
    XCTAssertNil(quickAsk.thread)
    XCTAssertEqual(quickAsk.asked, [])
  }

  func testRunIDsAreEscapedInPaths() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"a/b"}"#)
    server.reply("GET /api/runs/a/b/events", Self.finished)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Hello")
    XCTAssertTrue(
      server.calls.contains { $0.url.absoluteString.hasSuffix("/api/runs/a%2Fb/events") },
      server.calls.map(\.url.absoluteString).joined(separator: " "))
  }

  func testAStreamThatEndsEarlySaysSo() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"queued","runId":"r1"}"#)
    server.reply(
      "GET /api/runs/r1/events", Self.events(#"{"type":"CUSTOM","name":"run","value":{"status":"running","partial":"Half"}}"#))
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Hello")
    XCTAssertEqual(quickAsk.reply.text, "Half")
    XCTAssertNil(quickAsk.reply.end)
    XCTAssertEqual(quickAsk.phase, .ended)
    XCTAssertEqual(quickAsk.failure, "The reply stopped coming. Open in Browser to see the rest.")
  }

  func testAStoppedSilentAnswerSaysStopped() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("POST /api/turn", #"{"status":"silent","stopped":true}"#)
    let quickAsk = try makeQuickAsk(server)
    await ask(quickAsk, "Hello")
    XCTAssertEqual(quickAsk.reply.end, .stopped)
  }

  private func contentHeight(_ panel: NSWindow) -> CGFloat {
    panel.contentRect(forFrameRect: panel.frame).height
  }

  /// The panel takes the height of its content after layout, without a band above the field, and
  /// further layout passes leave it as it is.
  func testThePanelSettlesAtItsContentHeightWithNoBandAboveTheField() async throws {
    let quickAsk = try makeQuickAsk(NativeRouteProtocol.Server())
    let panel = QuickAskWindow(quickAsk: quickAsk).makePanel()
    defer { panel.close() }
    let alone = NSHostingView(rootView: QuickAskView(quickAsk: quickAsk, close: {}, openInBrowser: {}, addScreen: {}))
    let wanted = alone.fittingSize.height.rounded()
    XCTAssertLessThan(wanted, 80)
    panel.orderFront(nil)
    for _ in 0..<5 {
      panel.layoutIfNeeded()
      await Task.yield()
    }
    // Within a point: on a Retina screen SwiftUI measures the content in the panel at a half point
    // (57.5 where the view alone measures 57.0), and the panel rounds it to a whole point (58).
    try await waitUntil { abs(contentHeight(panel) - wanted) <= 1 }
    // The title bar's band would push the field down by its safe area while the height stays the
    // same: the field sits with as much room above it as below it (18 and 20 points on a Retina
    // screen); with the band it was 34.5 above and 3.5 below.
    let field = try XCTUnwrap(textFields(in: try XCTUnwrap(panel.contentView)).first)
    let inWindow = field.convert(field.bounds, to: nil)
    XCTAssertLessThanOrEqual(contentHeight(panel) - inWindow.maxY, inWindow.minY + 4)
    let settled = panel.frame
    for _ in 0..<20 {
      panel.contentView?.needsLayout = true
      panel.layoutIfNeeded()
      await Task.yield()
    }
    XCTAssertEqual(panel.frame, settled)
    XCTAssertEqual(panel.frame.width, QuickAskPanel.width)
  }

  private func textFields(in view: NSView) -> [NSTextField] {
    (view as? NSTextField).map { [$0] } ?? view.subviews.flatMap { textFields(in: $0) }
  }

  /// A panel with the quick request panel's style and no content of its own to measure.
  private func barePanel() -> QuickAskPanel {
    let panel = QuickAskPanel(
      contentRect: NSRect(x: 0, y: 0, width: QuickAskPanel.width, height: 80),
      styleMask: [.nonactivatingPanel, .titled, .closable, .fullSizeContentView], backing: .buffered, defer: true)
    panel.isReleasedWhenClosed = false
    return panel
  }

  func testAHeightWithinHalfAPointLeavesTheFrameAlone() {
    let panel = barePanel()
    defer { panel.close() }
    XCTAssertTrue(panel.fit(height: 120))
    XCTAssertEqual(contentHeight(panel), 120)
    let top = panel.frame.maxY
    XCTAssertFalse(panel.fit(height: 119.6))
    XCTAssertFalse(panel.fit(height: 120.4))
    XCTAssertEqual(contentHeight(panel), 120)
    XCTAssertTrue(panel.fit(height: 200.2))
    XCTAssertEqual(contentHeight(panel), 200)
    XCTAssertEqual(panel.frame.maxY, top)
  }

  func testOnlyTheLatestRequestedHeightIsAppliedAndNotDuringTheCall() async throws {
    let panel = barePanel()
    defer { panel.close() }
    panel.fit(height: 100)
    panel.requestHeight(300)
    panel.requestHeight(150)
    XCTAssertEqual(contentHeight(panel), 100)
    try await waitUntil { contentHeight(panel) == 150 }
    for _ in 0..<5 { await Task.yield() }
    XCTAssertEqual(contentHeight(panel), 150)
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<500 where !condition() {
      try await Task.sleep(for: .milliseconds(10))
    }
    XCTAssertTrue(condition())
  }
}

@MainActor
final class HotKeyTests: XCTestCase {
  func testTheChosenShortcutIsKept() throws {
    let suite = "AmateMacTests.\(UUID())"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    XCTAssertEqual(HotKey(defaults: defaults).choice, .optionCommandA)
    HotKey(defaults: defaults).select(.controlOptionCommandA)
    XCTAssertEqual(HotKey(defaults: defaults).choice, .controlOptionCommandA)
    defaults.set("unknown", forKey: HotKey.defaultsKey)
    XCTAssertEqual(HotKey(defaults: defaults).choice, .optionCommandA)
  }

  func testAShortcutTakenByAnotherAppIsReported() throws {
    let suite = "AmateMacTests.\(UUID())"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    var answer = OSStatus(eventHotKeyExistsErr)
    var tried: [HotKey.Choice] = []
    let hotKey = HotKey(defaults: defaults) { choice in
      tried.append(choice)
      return answer
    }
    hotKey.register()
    let taken = try XCTUnwrap(hotKey.failure)
    XCTAssertTrue(taken.contains("⌥⌘A"), taken)
    XCTAssertNotEqual(taken, HotKey.failureMessage(-50, label: "⌥⌘A"))
    answer = OSStatus(noErr)
    hotKey.select(.optionSpace)
    XCTAssertNil(hotKey.failure)
    XCTAssertEqual(tried, [.optionCommandA, .optionSpace])
  }
}

@MainActor
private final class Count {
  var value = 0
}
