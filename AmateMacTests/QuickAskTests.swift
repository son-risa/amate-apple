import Carbon.HIToolbox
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
    await ask(quickAsk, "Hello")
    XCTAssertEqual(quickAsk.account.status, .signedOut)
    XCTAssertFalse(quickAsk.account.client.hasSession)
    XCTAssertNotNil(quickAsk.failure)
    XCTAssertEqual(quickAsk.phase, .ended)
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
    server.reply(
      "GET /api/sessions",
      #"{"sessions":[{"id":"other","threadRef":"web:alice:other"},{"id":"s-1","threadRef":"\#(threadRef)"}]}"#)
    let url = await quickAsk.browserURL()
    XCTAssertEqual(url.absoluteString, "https://\(server.host)/s/s-1")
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

  func testAShortcutTakenByAnotherAppIsReported() {
    XCTAssertNil(HotKey.failureMessage(OSStatus(noErr), label: "⌥⌘A"))
    let taken = HotKey.failureMessage(OSStatus(eventHotKeyExistsErr), label: "⌥⌘A")
    XCTAssertTrue(taken?.contains("⌥⌘A") == true, taken ?? "nil")
    XCTAssertNotEqual(taken, HotKey.failureMessage(-50, label: "⌥⌘A"))
  }
}
