import XCTest

@testable import Amate

private func person(_ permissions: [String]?) -> Identity {
  Identity(user: "alice", companyName: nil, displayName: nil, permissions: permissions)
}

private func ids(_ permissions: [String]?) -> [String] {
  WorkspaceDestination.available(to: person(permissions)).map(\.id)
}

/// The More screen shows ten tiles to everyone; Inbox and Calendar only with the inbox permission,
/// and Loops only with the loops permission. Tiles sit under Your work, Automations and Tools and
/// settings, in that order (RD-136).
final class MoreTilesTests: XCTestCase {
  private let common = [
    "voice.html", "contexts", "files", "crons", "webhooks", "keychain", "apps", "memory", "skills",
    "settings",
  ]

  func testWithoutPermissionsOnlyTheCommonTilesShow() {
    XCTAssertEqual(ids(nil), common)
    XCTAssertEqual(ids([]), common)
    XCTAssertEqual(ids(["push"]), common)
  }

  func testInboxAndCalendarNeedTheInboxPermission() {
    XCTAssertEqual(ids(["inbox"]), ["inbox", "calendar"] + common)
  }

  func testLoopsNeedsTheLoopsPermission() {
    XCTAssertEqual(ids(["loops"]), common + ["loops"])
    XCTAssertEqual(ids(["inbox", "loops"]), ["inbox", "calendar"] + common + ["loops"])
  }

  func testTilesAreGroupedInSectionOrder() {
    let sections = WorkspaceDestination.sections(for: person(["inbox", "loops"]))
    XCTAssertEqual(sections.map(\.title), ["Your work", "Automations", "Tools and settings"])
    XCTAssertEqual(
      sections.map { $0.destinations.map(\.id) },
      [
        ["inbox", "calendar", "voice.html", "contexts", "files"],
        ["crons", "webhooks", "loops"],
        ["keychain", "apps", "memory", "skills", "settings"],
      ])
  }
}
