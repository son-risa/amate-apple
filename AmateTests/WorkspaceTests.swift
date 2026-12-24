import XCTest

@testable import Amate

@MainActor
private func signedInModel(_ server: NativeRouteProtocol.Server) throws -> (AppModel, String) {
  server.reply("DELETE /api/push/device", #"{"ok":true}"#)
  let model = AppModel(
    defaults: UserDefaults(suiteName: "workspace-\(server.host)")!,
    configuredURL: "https://\(server.host)", configuration: server.configuration)
  let client = try XCTUnwrap(model.client)
  try client.saveSession("signed-in-session")
  model.identity = Identity(user: "alice", companyName: nil, displayName: nil, permissions: ["push"])
  model.pushToken = "0a1b"
  return (model, client.baseURL.absoluteString + "alice")
}

private func savedAttachment(_ account: String) throws -> URL {
  let source = FileManager.default.temporaryDirectory.appendingPathComponent(
    "attachment-\(UUID().uuidString).txt")
  try Data("attached".utf8).write(to: source)
  defer { try? FileManager.default.removeItem(at: source) }
  let prepared = try AttachmentUpload.read(source)
  try AttachmentCache.write(prepared, account: account, generation: AttachmentCache.generation)
  return try AttachmentCache.directory(account: account).appendingPathComponent(prepared.sha)
}

@MainActor
private func waitForCall(_ server: NativeRouteProtocol.Server, _ route: String) async throws
  -> NativeRouteProtocol.Call
{
  for _ in 0..<500 {
    if let call = server.calls(to: route).first { return call }
    try await Task.sleep(for: .milliseconds(10))
  }
  return try XCTUnwrap(server.calls(to: route).first, "\(route) never arrived")
}

/// Signing out asks AMATE to forget this device's notice token, removes the account's drafts and
/// saved attachments, and removes the session. Changing workspace keeps the earlier sign-in and only
/// forgets the device there; the earlier workspace is signed out from the list (RD-68).
@MainActor
final class SignOutTests: XCTestCase {
  func testSignOutForgetsTheDeviceAndRemovesWhatTheAccountLeftOnIt() async throws {
    let server = NativeRouteProtocol.Server()
    let (model, account) = try signedInModel(server)
    let client = try XCTUnwrap(model.client)
    let draft = DraftStore(account: account, thread: "web:alice:one")
    try draft.write(.init(text: "unsent"))
    let attachment = try savedAttachment(account)
    XCTAssertTrue(FileManager.default.fileExists(atPath: draft.file.path))
    XCTAssertTrue(FileManager.default.fileExists(atPath: attachment.path))

    model.signOut()

    let removal = try await waitForCall(server, "DELETE /api/push/device")
    XCTAssertEqual(removal.parameters["token"], "0a1b")
    XCTAssertFalse(FileManager.default.fileExists(atPath: draft.file.path))
    XCTAssertFalse(FileManager.default.fileExists(atPath: attachment.path))
    XCTAssertFalse(client.hasSession)
    XCTAssertNil(client.vault.read())
  }

  func testChangingWorkspaceKeepsTheOldSignInButForgetsTheDevice() async throws {
    let server = NativeRouteProtocol.Server()
    let (model, account) = try signedInModel(server)
    let old = try XCTUnwrap(model.client)
    let draft = DraftStore(account: account, thread: "web:alice:one")
    try draft.write(.init(text: "unsent"))

    try model.selectWorkspace("https://\(UUID().uuidString.lowercased()).example")

    let removal = try await waitForCall(server, "DELETE /api/push/device")
    XCTAssertEqual(removal.parameters["token"], "0a1b")
    XCTAssertTrue(FileManager.default.fileExists(atPath: draft.file.path))
    XCTAssertEqual(old.vault.read(), "signed-in-session")
    XCTAssertTrue(model.signedInWorkspaces().contains(old.baseURL))
    XCTAssertFalse(model.client === old)
    old.signOut()
  }

  func testSigningOutOfAnEarlierWorkspaceFromTheListRemovesWhatItLeft() async throws {
    let server = NativeRouteProtocol.Server()
    let (model, account) = try signedInModel(server)
    let old = try XCTUnwrap(model.client)
    old.vault.setUser("alice")
    let draft = DraftStore(account: account, thread: "web:alice:one")
    try draft.write(.init(text: "unsent"))
    let attachment = try savedAttachment(account)
    try model.selectWorkspace("https://\(UUID().uuidString.lowercased()).example")
    _ = try await waitForCall(server, "DELETE /api/push/device")
    let removals = server.calls(to: "DELETE /api/push/device").count

    model.signOut(of: old.baseURL)

    for _ in 0..<500 where server.calls(to: "DELETE /api/push/device").count == removals {
      try await Task.sleep(for: .milliseconds(10))
    }
    XCTAssertEqual(server.calls(to: "DELETE /api/push/device").count, removals + 1)
    XCTAssertFalse(FileManager.default.fileExists(atPath: draft.file.path))
    XCTAssertFalse(FileManager.default.fileExists(atPath: attachment.path))
    XCTAssertNil(old.vault.read())
    XCTAssertFalse(model.signedInWorkspaces().contains(old.baseURL))
  }
}

/// A workspace address is an HTTPS origin; HTTP only for local and private hosts in development
/// builds (RD-81). Adapted from upstream/qm-ios/QMTests/WorkspacePickerTests.swift.
@MainActor
final class WorkspaceAddressTests: XCTestCase {
  func testAddressesWithAPathOrSignInDetailsAreRefused() {
    for raw in [
      "https://user:secret@qm.example", "https://user@qm.example", "https://qm.example/private",
      "https://qm.example?token=secret", "https://qm.example#section", "file:///tmp/test",
      "ftp://qm.example", "",
    ] {
      XCTAssertNil(AppModel.workspaceURL(raw), raw)
    }
  }

  func testAnHTTPSOriginIsAccepted() {
    XCTAssertEqual(AppModel.workspaceURL("https://QM.example:443/")?.absoluteString, "https://qm.example")
    XCTAssertEqual(AppModel.workspaceURL("qm.example.com")?.absoluteString, "https://qm.example.com")
  }

  func testHTTPIsOnlyForLocalAndPrivateHosts() {
    XCTAssertNil(AppModel.workspaceURL("http://remote.example"))
    XCTAssertNil(AppModel.workspaceURL("http://remote.example:8113"))
    XCTAssertNil(AppModel.workspaceURL("http://foo.10.0.0.1"))
    XCTAssertNil(AppModel.workspaceURL("http://10.0.0.1.foo"))
    #if DEBUG
      XCTAssertEqual(
        AppModel.workspaceURL("http://localhost:8765")?.absoluteString, "http://localhost:8765")
      XCTAssertEqual(
        AppModel.workspaceURL("http://192.168.1.20:8113/")?.absoluteString, "http://192.168.1.20:8113")
    #else
      XCTAssertNil(AppModel.workspaceURL("http://localhost:8765"))
    #endif
  }

  func testARefusedAddressKeepsTheCurrentWorkspace() throws {
    let model = AppModel(
      defaults: UserDefaults(suiteName: "address-\(UUID().uuidString)")!,
      configuredURL: "https://qm.example")
    let client = model.client
    XCTAssertThrowsError(try model.selectWorkspace("http://remote.example"))
    XCTAssertTrue(model.client === client)
  }
}
