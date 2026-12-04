import XCTest

@testable import Amate

/// AMATE words its error messages in the language each request asks for
/// (patches/qm-ios/0009-accept-language.patch).
final class AcceptLanguageTests: XCTestCase {
  private let available = ["en", "ja"]

  func testJapanesePreferenceAsksForJapanese() {
    XCTAssertEqual(APIClient.acceptLanguage(preferences: ["ja-JP", "en-US"], available: available), "ja")
  }

  func testEnglishPreferenceAsksForEnglish() {
    XCTAssertEqual(APIClient.acceptLanguage(preferences: ["en-GB", "ja-JP"], available: available), "en")
  }

  func testTheAppsLanguagesAreTheChoices() {
    XCTAssertTrue(available.contains(APIClient.acceptLanguage()), APIClient.acceptLanguage())
  }

  @MainActor
  func testEveryRequestCarriesTheLanguage() throws {
    let client = APIClient(baseURL: URL(string: "https://amate.invalid")!)
    let request = try client.request("api/me")
    XCTAssertEqual(request.value(forHTTPHeaderField: "Accept-Language"), APIClient.acceptLanguage())
  }
}
