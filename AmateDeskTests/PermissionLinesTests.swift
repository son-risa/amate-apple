import XCTest

@testable import AmateDesk

final class PermissionLinesTests: XCTestCase {
  private func english(_ permissions: DeskPermissions?, background: Bool) -> [String] {
    PermissionLines.lines(permissions, allowedInBackground: background).map(\.key)
  }

  func testEachRowSaysInWordsWhetherItIsAllowed() {
    XCTAssertEqual(
      english(DeskPermissions(accessibility: true, screenRecording: false), background: true),
      ["Accessibility: Allowed", "Screen Recording: Not Allowed", "Running in the Background: Allowed"])
    XCTAssertEqual(
      english(DeskPermissions(accessibility: false, screenRecording: true), background: false),
      ["Accessibility: Not Allowed", "Screen Recording: Allowed", "Running in the Background: Not Allowed"])
  }

  func testOnlyTheBackgroundRowShowsWhenThePermissionsCouldNotBeRead() {
    XCTAssertEqual(english(nil, background: true), ["Running in the Background: Allowed"])
  }

  func testTheHintShowsOnlyWhenAPermissionIsMissing() {
    XCTAssertNil(PermissionLines.hint(DeskPermissions(accessibility: true, screenRecording: true)))
    XCTAssertNil(PermissionLines.hint(nil))
    XCTAssertEqual(
      PermissionLines.hint(DeskPermissions(accessibility: true, screenRecording: false))?.key,
      "To allow, choose “Ask for Permissions…” or “Open Privacy & Security Settings”.")
  }

  func testTheRowsHaveJapanese() throws {
    let path = try XCTUnwrap(Bundle.main.path(forResource: "ja", ofType: "lproj"))
    let ja = try XCTUnwrap(Bundle(path: path))
    let keys =
      english(DeskPermissions(accessibility: true, screenRecording: true), background: true)
      + english(DeskPermissions(accessibility: false, screenRecording: false), background: false)
      + [PermissionLines.hint(DeskPermissions(accessibility: false, screenRecording: false))!.key]
    let values = keys.map { ja.localizedString(forKey: $0, value: "(missing)", table: nil) }
    XCTAssertEqual(
      values,
      [
        "アクセシビリティ: 許可済み", "画面収録: 許可済み", "バックグラウンドでの実行: 許可済み",
        "アクセシビリティ: 未許可", "画面収録: 未許可", "バックグラウンドでの実行: 未許可",
        "許可するには、「許可を求める…」か「プライバシーとセキュリティの設定を開く」を選んでください。",
      ])
  }
}
