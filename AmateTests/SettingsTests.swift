import XCTest

@testable import Amate

/// Restores the device settings a test touches, so the other tests see what they saw before.
@MainActor
private func keeping(_ keys: [String], _ body: () throws -> Void) rethrows {
  let defaults = UserDefaults.standard
  let before = keys.map { defaults.object(forKey: $0) }
  defer {
    for (key, value) in zip(keys, before) {
      if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
    }
  }
  try body()
}

/// Without a workspace address of its own the app calls the address the build setting gives (RD-131).
@MainActor
final class WorkspaceOriginSettingTests: XCTestCase {
  func testWithoutAChosenAddressTheBuildSettingIsCalled() throws {
    let defaults = UserDefaults(suiteName: "st001-\(UUID().uuidString)")!
    let model = AppModel(defaults: defaults)
    XCTAssertEqual(try XCTUnwrap(model.client).baseURL.absoluteString, "https://app.amate.ai")
    XCTAssertEqual(
      Bundle.main.object(forInfoDictionaryKey: "QMBaseURL") as? String, "https://app.amate.ai")
  }

  func testAChosenAddressIsUsedInstead() throws {
    let defaults = UserDefaults(suiteName: "st001-\(UUID().uuidString)")!
    defaults.set("https://chosen.example", forKey: "workspaceOrigin")
    let model = AppModel(defaults: defaults)
    XCTAssertEqual(try XCTUnwrap(model.client).baseURL.host, "chosen.example")
  }
}

private let palette = NativeThemePalette(
  name: "Sample", background: .init(red: 0.1, green: 0.2, blue: 0.3),
  foreground: .init(red: 0.9, green: 0.8, blue: 0.7))

/// The imported colors reach the screen only while the appearance setting is custom (RD-132).
@MainActor
final class AppearanceSettingTests: XCTestCase {
  func testOnlyCustomAppliesTheImportedPalette() throws {
    try keeping(["appearance", "importedTheme"]) {
      let defaults = UserDefaults.standard
      defaults.set(try JSONEncoder().encode(palette), forKey: "importedTheme")
      for value in [nil, "system", "light", "dark"] {
        if let value { defaults.set(value, forKey: "appearance") } else {
          defaults.removeObject(forKey: "appearance")
        }
        let store = NativeThemeStore()
        XCTAssertNotNil(store.palette, "the palette stays on the device")
        XCTAssertNil(store.active, "appearance \(value ?? "unset")")
      }
      defaults.set("custom", forKey: "appearance")
      XCTAssertEqual(NativeThemeStore().active, palette)
    }
  }
}

/// An imported theme is kept, read back, removed, and a value that cannot be read is no theme (RD-134).
@MainActor
final class ImportedThemeSettingTests: XCTestCase {
  func testAnInstalledThemeIsReadBackAndRemovingItDeletesIt() throws {
    try keeping(["importedTheme"]) {
      UserDefaults.standard.removeObject(forKey: "importedTheme")
      try NativeThemeStore().install(palette)
      XCTAssertEqual(NativeThemeStore().palette, palette)
      try NativeThemeStore().install(nil)
      XCTAssertNil(NativeThemeStore().palette)
      XCTAssertNil(UserDefaults.standard.data(forKey: "importedTheme"))
    }
  }

  func testAValueThatCannotBeReadIsNoTheme() {
    keeping(["importedTheme"]) {
      UserDefaults.standard.set(Data("not a palette".utf8), forKey: "importedTheme")
      XCTAssertNil(NativeThemeStore().palette)
    }
  }
}

private func conversation(_ id: String, surface: String) -> String {
  #"{"id":"\#(id)","scopeId":"personal:alice","threadRef":"\#(surface):alice:\#(id)","surface":"\#(surface)"}"#
}

/// Web only narrows the list on the screen and in the request (RD-133).
@MainActor
final class WebOnlySettingTests: XCTestCase {
  func testWebOnlyNarrowsTheListAndTheRequest() async throws {
    let server = NativeRouteProtocol.Server()
    server.reply("GET /me", #"{"user":"alice"}"#)
    server.reply("GET /api/contexts", #"{"contexts":[]}"#)
    let web = conversation("w", surface: "web")
    let slack = conversation("s", surface: "slack")
    server.reply("GET /api/sessions", #"{"sessions":[\#(web),\#(slack)]}"#)
    let model = AppModel(
      defaults: UserDefaults(suiteName: "st006-\(server.host)")!,
      configuredURL: "https://\(server.host)", configuration: server.configuration)
    try XCTUnwrap(model.client).saveSession("signed-in-session")
    defer { model.signOut() }

    await model.load()
    XCTAssertEqual(Set(model.visibleConversations(webOnly: false).map(\.id)), ["w", "s"])
    XCTAssertEqual(model.visibleConversations(webOnly: true).map(\.id), ["w"])
    XCTAssertNil(server.calls(to: "GET /api/sessions").last?.parameters["surface"])

    await model.narrow(webOnly: true)
    XCTAssertEqual(server.calls(to: "GET /api/sessions").last?.parameters["surface"], "web")

    await model.narrow(webOnly: false)
    XCTAssertNil(server.calls(to: "GET /api/sessions").last?.parameters["surface"])
    XCTAssertEqual(server.calls(to: "GET /api/sessions").count, 3)
  }
}

/// The model picks are kept per workspace address (RD-135).
@MainActor
final class ModelPicksSettingTests: XCTestCase {
  func testPicksComeBackForTheirAddressOnly() {
    let first = APIClient(baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!)
    let second = APIClient(baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example")!)
    let keys = [first, second].map { "model-picks:" + $0.baseURL.absoluteString }
    keeping(keys) {
      let picks = [ModelPick(value: "model-a", effort: "high", fast: true)]
      ModelPicks(client: first).save(picks)
      XCTAssertNotNil(UserDefaults.standard.data(forKey: keys[0]))
      XCTAssertEqual(ModelPicks(client: first).entries, picks)
      XCTAssertEqual(ModelPicks(client: second).entries, [])
    }
  }
}
