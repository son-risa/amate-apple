import XCTest

@testable import Amate

private func conversation(_ thread: String, at time: Double?) -> Conversation {
  Conversation(
    id: thread, scopeId: "personal:test", threadRef: thread, surface: "web", canContinue: true,
    lastActivityAt: time)
}

/// The conversation list shows the workspace's conversations together with the drafts kept on the
/// device for conversations the workspace does not list, newest activity first (RD-138).
final class DraftListTests: XCTestCase {
  private func save(_ account: String, _ thread: String, text: String, at time: Double?) throws {
    try DraftStore(account: account, thread: thread).write(
      .init(text: text, conversation: conversation(thread, at: time)))
  }

  func testDraftsJoinTheListUnlessTheWorkspaceHasTheSameThread() throws {
    let account = "draft-list-\(UUID().uuidString)"
    defer { DraftStore.removeAccount(account) }
    try save(account, "web:a", text: "already on the workspace", at: 400)
    try save(account, "web:c", text: "only on this device", at: 200)

    let merged = DraftStore.merging(
      [conversation("web:a", at: 100), conversation("web:b", at: 300)], account: account)

    XCTAssertEqual(merged.map(\.threadRef), ["web:b", "web:c", "web:a"])
    XCTAssertEqual(merged.map { $0.localOnly == true }, [false, true, false])
    XCTAssertEqual(merged.last?.lastActivityAt, 100)
  }

  func testADraftWithoutActivityComesFirst() throws {
    let account = "draft-list-\(UUID().uuidString)"
    defer { DraftStore.removeAccount(account) }
    try save(account, "web:new", text: "not sent yet", at: nil)

    let merged = DraftStore.merging([conversation("web:b", at: 300)], account: account)

    XCTAssertEqual(merged.map(\.threadRef), ["web:new", "web:b"])
  }

  func testAnEmptyDraftIsNotListedAndTheTitleIsTheFirstEightyCharacters() throws {
    let account = "draft-list-\(UUID().uuidString)"
    defer { DraftStore.removeAccount(account) }
    let long = String(repeating: "x", count: 100)
    try save(account, "web:empty", text: "", at: 500)
    try save(account, "web:long", text: long, at: 200)

    let merged = DraftStore.merging([], account: account)

    XCTAssertEqual(merged.map(\.threadRef), ["web:long"])
    XCTAssertEqual(merged.first?.title, String(long.prefix(80)))
  }
}

/// A theme file of up to 2 MB is read; a larger one is refused with a message saying so (RD-140).
final class ThemeFileSizeTests: XCTestCase {
  private let limit = 2 * 1024 * 1024
  private let message = "Choose a theme file smaller than 2 MB."

  private func theme(bytes: Int) -> Data {
    var data = Data(#"{"name":"Padded","colors":{"editor.background":"#101010"}}"#.utf8)
    data.append(Data(repeating: UInt8(ascii: " "), count: bytes - data.count))
    return data
  }

  func testAThemeOfExactlyTwoMegabytesIsRead() throws {
    let palette = try NativeThemePalette.read(theme(bytes: limit), filename: "padded.json")
    XCTAssertEqual(palette.name, "Padded")
  }

  func testALargerThemeIsRefused() {
    XCTAssertThrowsError(
      try NativeThemePalette.read(theme(bytes: limit + 1), filename: "padded.json")
    ) { error in
      XCTAssertEqual((error as? LocalizedError)?.errorDescription, message)
    }
  }
}

#if os(iOS)
  /// Reopening the app asks the workspace only when a sign-in is saved; when the workspace cannot
  /// be reached the sign-in is kept and the error shows, and a later retry clears it (RD-139).
  @MainActor
  final class RestoreTests: XCTestCase {
    private func model(_ server: NativeRouteProtocol.Server) -> AppModel {
      AppModel(
        defaults: UserDefaults(suiteName: "restore-\(server.host)")!,
        configuredURL: "https://\(server.host)", configuration: server.configuration)
    }

    func testWithoutASavedSignInNothingIsAsked() async throws {
      let server = NativeRouteProtocol.Server()
      let model = model(server)
      let client = try XCTUnwrap(model.client)
      XCTAssertFalse(client.hasSession)

      await model.restore()

      XCTAssertTrue(server.calls.isEmpty)
      XCTAssertNil(model.error)
    }

    func testAnUnreachableWorkspaceKeepsTheSignInUntilARetryWorks() async throws {
      let server = NativeRouteProtocol.Server()
      server.reply("GET /me", status: 503, "{}")
      server.reply("GET /api/sessions", #"{"sessions":[]}"#)
      server.reply("GET /api/contexts", #"{"contexts":[]}"#)
      let model = model(server)
      let client = try XCTUnwrap(model.client)
      try client.saveSession("restore-session")
      defer { model.signOut() }

      await model.restore()

      XCTAssertNotNil(model.error)
      XCTAssertTrue(client.hasSession)
      XCTAssertNil(model.identity)

      server.reply("GET /me", #"{"user":"alice"}"#)
      await model.restore()

      XCTAssertNil(model.error)
      XCTAssertEqual(model.identity?.user, "alice")
      XCTAssertEqual(server.calls(to: "GET /me").count, 2)
    }
  }
#endif
