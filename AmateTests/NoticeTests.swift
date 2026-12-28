import UserNotifications
import XCTest

@testable import Amate

private let row =
  #"{"id":"notified","scopeId":"personal:alice","threadRef":"web:alice:notified","surface":"web","canContinue":true}"#

@MainActor
private func workspaceModel(_ server: NativeRouteProtocol.Server, permissions: [String]) throws
  -> AppModel
{
  let model = AppModel(
    defaults: UserDefaults(suiteName: "notice-\(server.host)")!,
    configuredURL: "https://\(server.host)", configuration: server.configuration)
  try XCTUnwrap(model.client).saveSession("notice-session")
  model.identity = Identity(user: "alice", companyName: nil, displayName: nil, permissions: permissions)
  return model
}

/// Tapping a notice opens the conversation it names; a notice for the conversation already open
/// is not shown as a banner (RD-77).
@MainActor
final class NoticeOpeningTests: XCTestCase {
  func testTappedNoticeOpensTheConversationItNames() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /api/sessions/row", #"{"session":\#(row)}"#)
    let model = try workspaceModel(server, permissions: [])
    defer { model.signOut() }

    await model.openNotified("notified")

    XCTAssertEqual(server.calls(to: "GET /api/sessions/row").first?.parameters["id"], "notified")
    XCTAssertEqual(model.notifiedConversation?.id, "notified")
    XCTAssertEqual(model.notifiedConversation?.threadRef, "web:alice:notified")
  }

  func testNoticeForTheOpenConversationIsNotShown() {
    XCTAssertEqual(
      AppDelegate.presentation(threadRef: "web:alice:one", openThread: "web:alice:one"), [])
    XCTAssertEqual(
      AppDelegate.presentation(threadRef: "web:alice:two", openThread: "web:alice:one"),
      [.banner, .list, .sound])
    XCTAssertEqual(
      AppDelegate.presentation(threadRef: "web:alice:two", openThread: nil), [.banner, .list, .sound])
    XCTAssertEqual(AppDelegate.presentation(threadRef: nil, openThread: nil), [.banner, .list, .sound])
  }
}

/// The app registers for notices only for a person AMATE lets receive them, and sends the device
/// token only to the workspace (RD-80).
@MainActor
final class NoticeRegistrationTests: XCTestCase {
  func testWithoutThePushPermissionTheTokenIsNotSent() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("PUT /api/push/device", #"{"ok":true}"#)
    let model = try workspaceModel(server, permissions: ["inbox"])
    defer { model.signOut() }

    await model.registerPushDevice("0a1b")

    XCTAssertTrue(server.calls(to: "PUT /api/push/device").isEmpty)
  }

  func testWithThePushPermissionTheTokenGoesOnlyToTheWorkspace() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("PUT /api/push/device", #"{"ok":true}"#)
    let model = try workspaceModel(server, permissions: ["push"])
    defer { model.signOut() }

    await model.registerPushDevice("0a1b")

    let calls = server.calls(to: "PUT /api/push/device")
    XCTAssertEqual(calls.count, 1)
    XCTAssertEqual(calls.first?.url.host, server.host)
    XCTAssertEqual(calls.first?.json["token"] as? String, "0a1b")
  }

  /// A Debug build, which the tests run, sends development as the APNs environment (RD-137).
  func testADebugBuildRegistersForTheDevelopmentEnvironment() async throws {
    XCTAssertEqual(
      Bundle.main.object(forInfoDictionaryKey: "QMAPSEnvironment") as? String, "development")
    let server = NativeRouteProtocol.Server()
    server.reply("PUT /api/push/device", #"{"ok":true}"#)
    let model = try workspaceModel(server, permissions: ["push"])
    defer { model.signOut() }

    await model.registerPushDevice("0a1b")

    let calls = server.calls(to: "PUT /api/push/device")
    XCTAssertEqual(calls.first?.json["environment"] as? String, "development")
  }

  /// Loading a person without the push permission does not start asking for notice permission.
  /// The case with the permission is not run here: it would raise the system prompt.
  func testLoadingWithoutThePushPermissionDoesNotAskForNotices() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /me", #"{"user":"alice","permissions":["inbox"]}"#)
    server.reply("GET /api/contexts", #"{"contexts":[]}"#)
    server.reply("GET /api/sessions", #"{"sessions":[]}"#)
    let model = try workspaceModel(server, permissions: [])
    defer { model.signOut() }

    await model.load()
    XCTAssertEqual(model.identity?.user, "alice")

    let asked = try XCTUnwrap(
      Mirror(reflecting: model).children.first { $0.label == "_pushAccount" || $0.label == "pushAccount" })
    XCTAssertNil(asked.value as? String)
  }
}
