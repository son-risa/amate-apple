import UIKit
import XCTest

@testable import Amate

private var info: [String: Any] { Bundle.main.infoDictionary ?? [:] }

private func japaneseString(_ key: String) throws -> String? {
  let path = try XCTUnwrap(
    Bundle.main.path(forResource: "InfoPlist", ofType: "strings", inDirectory: nil, forLocalization: "ja"),
    "ja.lproj/InfoPlist.strings is missing")
  return NSDictionary(contentsOfFile: path)?[key] as? String
}

/// qm and qm-desktop are registered only to receive answers the browser sheet started; the app
/// itself does not act on links (RD-75).
@MainActor
final class URLSchemeTests: XCTestCase {
  func testOnlyTheQMSchemesAreRegistered() {
    let types = info["CFBundleURLTypes"] as? [[String: Any]] ?? []
    let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
    XCTAssertEqual(schemes.sorted(), ["qm", "qm-desktop"])
  }

  func testTheAppDelegateDoesNotTakeLinks() {
    let delegate = AppDelegate()
    XCTAssertFalse(
      delegate.responds(to: #selector(UIApplicationDelegate.application(_:open:options:))))
    XCTAssertFalse(
      delegate.responds(
        to: #selector(UIApplicationDelegate.application(_:continue:restorationHandler:))))
  }

  /// Upstream's RootView passes every opened link to openWorkspaceLink, which would offer to
  /// switch to the link's origin (patches/qm-ios/0015 turns it off).
  func testAWorkspaceLinkFromElsewhereChangesNothing() throws {
    let defaults = UserDefaults(suiteName: "workspace-link-\(UUID().uuidString)")!
    let model = AppModel(defaults: defaults, configuredURL: "https://qm.example")
    let client = try XCTUnwrap(model.client)
    for link in [
      "qm://workspace?origin=https%3A%2F%2Fother.example",
      "qm://workspace?origin=https://other.example",
      "qm://workspace?origin=not%20a%20url",
    ] {
      model.openWorkspaceLink(try XCTUnwrap(URL(string: link)))
      XCTAssertNil(model.linkedWorkspace, link)
      XCTAssertNil(model.error, link)
      XCTAssertFalse(model.confirmLinkedWorkspace(), link)
      XCTAssertTrue(model.client === client, link)
      XCTAssertNil(defaults.string(forKey: "workspaceOrigin"), link)
    }
  }
}

/// No App Transport Security exception (RD-82).
final class TransportSecurityTests: XCTestCase {
  func testNoTransportSecurityException() {
    XCTAssertNil(info["NSAppTransportSecurity"])
  }
}

/// The microphone and camera are asked for with a sentence in English and Japanese; the
/// microphone sentence says where recordings and live voice go (RD-84).
final class UsageDescriptionTests: XCTestCase {
  func testMicrophoneSentenceSaysWhereTheAudioGoes() throws {
    let english = try XCTUnwrap(info["NSMicrophoneUsageDescription"] as? String)
    XCTAssertTrue(english.contains("Dictation recordings are sent to your workspace"), english)
    XCTAssertTrue(english.contains("transcribed by OpenAI"), english)
    XCTAssertTrue(english.contains("Live voice audio is sent while connected"), english)

    let japanese = try XCTUnwrap(try japaneseString("NSMicrophoneUsageDescription"))
    XCTAssertTrue(japanese.contains("ワークスペースに送られ"), japanese)
    XCTAssertTrue(japanese.contains("OpenAI が文字にします"), japanese)
    XCTAssertTrue(japanese.contains("音声で話している間は、声が送られます"), japanese)
  }

  func testCameraSentenceInBothLanguages() throws {
    let english = try XCTUnwrap(info["NSCameraUsageDescription"] as? String)
    XCTAssertTrue(english.contains("camera"), english)
    let japanese = try XCTUnwrap(try japaneseString("NSCameraUsageDescription"))
    XCTAssertTrue(japanese.contains("カメラ"), japanese)
  }
}

/// Background modes are only audio and voip, for a live voice call (RD-85).
final class BackgroundModeTests: XCTestCase {
  func testOnlyAudioAndVoip() {
    XCTAssertEqual((info["UIBackgroundModes"] as? [String])?.sorted(), ["audio", "voip"])
  }
}

/// The app carries no OpenAI key (RD-79). Sending audio over WebRTC itself is not tested here.
final class VoiceKeyTests: XCTestCase {
  func testInfoPlistHoldsNoOpenAIKey() {
    for (key, value) in info {
      XCTAssertFalse(key.lowercased().contains("openai"), key)
      if let text = value as? String { XCTAssertFalse(text.hasPrefix("sk-"), key) }
    }
  }

  func testTheAppBundleHoldsNoOpenAIKeyOrAddress() throws {
    let files = try FileManager.default.contentsOfDirectory(
      at: Bundle.main.bundleURL, includingPropertiesForKeys: [.isRegularFileKey])
      .filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
    XCTAssertFalse(files.isEmpty)
    for file in files {
      let data = try Data(contentsOf: file, options: .mappedIfSafe)
      for needle in ["sk-proj-", "api.openai.com"] {
        XCTAssertNil(data.range(of: Data(needle.utf8)), "\(needle) in \(file.lastPathComponent)")
      }
    }
  }
}
