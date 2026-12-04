import XCTest

@testable import Amate

/// What qm's APIClient shows for an error answer (patches/qm-ios/0008-not-found-notice.patch).
final class ErrorMessageTests: XCTestCase {
  private func message(_ status: Int, _ body: String?) -> String {
    APIClient.errorMessage(status: status, data: body.map { Data($0.utf8) })
  }

  func testNotFoundCodeIsNotShown() {
    XCTAssertEqual(
      message(404, #"{"error":"not_found"}"#),
      "This is no longer available. It may have been deleted, or you no longer have access.")
  }

  func testOtherCodesFallBackToTheStatus() {
    XCTAssertEqual(
      message(403, #"{"error":"forbidden"}"#), "You don’t have access to this action or feature.")
    XCTAssertEqual(
      message(404, #"{"error":"feature_disabled"}"#),
      "This item or feature is not available on this workspace.")
  }

  func testSentencesFromTheServerAreKept() {
    XCTAssertEqual(message(400, #"{"message":"Title is required."}"#), "Title is required.")
    XCTAssertEqual(message(400, #"{"message":"題名が要ります。"}"#), "題名が要ります。")
    XCTAssertEqual(message(422, #"{"error":"Pick a time in the future."}"#), "Pick a time in the future.")
  }

  func testUnknownStatusNamesAmate() {
    let shown = message(502, nil)
    XCTAssertTrue(shown.contains("502"), shown)
    XCTAssertFalse(shown.contains("QM"), shown)
  }

  func testOnlyA404IsNotFound() {
    XCTAssertTrue(QMError.rejected("x", status: 404).isNotFound)
    XCTAssertFalse(QMError.rejected("x", status: 403).isNotFound)
    XCTAssertFalse(QMError.rejected("x").isNotFound)
    XCTAssertFalse(QMError.message("x").isNotFound)
  }
}
