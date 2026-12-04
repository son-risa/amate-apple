import XCTest

@testable import Amate

final class AppDelegateTests: XCTestCase {
  func testShowsOnlyNoticesThatCarryAConversation() {
    XCTAssertTrue(AppDelegate.isAmateNotice(["sessionId": "s1"]))
    XCTAssertTrue(AppDelegate.isAmateNotice(["threadRef": "t1"]))
    XCTAssertFalse(AppDelegate.isAmateNotice([:]))
    XCTAssertFalse(AppDelegate.isAmateNotice(["sessionId": 1]))
    // rust-idp's approval notice: not shown now that the app has no approvals.
    XCTAssertFalse(AppDelegate.isAmateNotice(["type": "ciba_request", "auth_req_id": "r1"]))
  }
}
