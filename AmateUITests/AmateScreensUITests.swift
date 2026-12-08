import XCTest

/// Opens the app's main screens in Japanese against scripts/fake-qm-server.py and keeps
/// a screenshot and the accessibility tree of each. A screen that does not open is written down
/// and skipped; only a crash fails the test. A More tile that does not open, or that leaves the
/// app off the More screen, is tried once more after relaunching the app, so one slow screen on
/// the CI simulator does not take the rest of the tour with it.
@MainActor
final class AmateScreensUITests: XCTestCase {
  private var app: XCUIApplication!
  private var shown: [String] = []
  private var missed: [String] = []

  /// The More tiles, in the order upstream lists them. qm's titles are plain strings, so they
  /// stay English until a patch routes them through the catalog; the Japanese is tried too.
  private let tiles: [(name: String, labels: [String])] = [
    ("inbox", ["Inbox", "受信箱"]),
    ("calendar", ["Calendar", "カレンダー"]),
    ("projects", ["Projects", "プロジェクト"]),
    ("files", ["Files", "ファイル"]),
    ("crons", ["Crons", "定期実行"]),
    ("webhooks", ["Webhooks", "Webhook"]),
    ("loops", ["Loops", "ループ"]),
    ("keychain", ["Keychain", "キーチェーン", "鍵束"]),
    ("apps", ["Apps", "アプリ"]),
    ("memory", ["Memory", "メモリ"]),
    ("skills", ["Skills", "スキル"]),
    ("settings", ["Settings", "設定"]),
    // Last: it may ask for the microphone.
    ("talk", ["Talk to QM", "Talk to AMATE", "AMATE と話す"]),
  ]

  func testTourAmateScreens() throws {
    continueAfterFailure = true
    app = XCUIApplication()
    app.launchArguments = [
      "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
      "-workspaceOrigin", "http://localhost:8765",
      "-AmateUITestSession", "ui-test-session",
    ]
    app.launch()

    // The bottom nav appears once the workspace has answered `me`.
    let nav = element(["Conversations", "会話"], timeout: 30)
    capture("01-amate-start")
    guard nav != nil else {
      missed.append("workspace (no bottom nav)")
      finish()
      return
    }

    if tap(["Conversations", "会話"]) {
      capture("02-conversations")
      // The first conversation the fake workspace lists.
      if tap(["Quarterly planning notes"]) {
        sleep(3)
        capture("03-conversation")
      } else {
        missed.append("conversation")
      }
    } else {
      missed.append("conversations")
    }

    if tap(["New chat", "新しい会話"]) {
      sleep(2)
      capture("04-new-chat")
    } else {
      missed.append("new-chat")
    }

    if tap(["Conversations", "会話"]), tap(["Search", "検索"]) {
      sleep(2)
      capture("05-search")
      goBack()
    } else {
      missed.append("search")
    }

    if tap(["Account and settings", "アカウントと設定"]) {
      sleep(1)
      capture("06-account-menu")
      // Closes the menu without choosing anything.
      app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.95)).tap()
    } else {
      missed.append("account-menu")
    }

    if tap(["More", "その他"]) {
      sleep(1)
      capture("07-more")
      for (index, tile) in tiles.enumerated() {
        let name = String(format: "%02d-more-%@", 8 + index, tile.name)
        if !tolerant({ onMore() && open(tile.labels, as: name) }),
          !tolerant({ relaunchToMore() && open(tile.labels, as: name) })
        {
          missed.append("more-\(tile.name)")
        }
      }
    } else {
      missed.append("more")
    }
    finish()
  }

  /// A conversation still in the list whose project the user was removed from: the fake
  /// workspace answers 404 {"error":"not_found"}, as AMATE does. The screen must say so in
  /// Japanese instead of showing the code, and offer the list instead of a retry that cannot work.
  func testRemovedConversation() throws {
    app = XCUIApplication()
    app.launchArguments = [
      "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
      "-workspaceOrigin", "http://localhost:8765",
      "-AmateUITestSession", "ui-test-session",
    ]
    let notice = app.staticTexts["見られません。消されたか、見る権限が無くなりました。"]
    XCTAssertTrue(openRemovedConversation(showing: notice), "Japanese notice for 404 not_found")
    capture("21-removed-conversation")
    XCTAssertFalse(app.staticTexts["not_found"].exists, "the server's code is shown")
    XCTAssertFalse(app.buttons["やり直す"].exists, "a retry that cannot work is offered")
    XCTAssertTrue(backToConversations(), "back to conversations opens the list")
    finish()
  }

  /// On the CI simulator the first launch sometimes shows no bottom nav within 30 seconds, and
  /// a tap on the conversation sometimes opens nothing. Each is tried once more from a fresh
  /// launch, as the tour does for the More tiles; what the screen must show is not relaxed.
  private func openRemovedConversation(showing notice: XCUIElement) -> Bool {
    for attempt in 0..<2 {
      if attempt > 0 { app.terminate() }
      app.launch()
      guard element(["Conversations", "会話"], timeout: 30) != nil,
        tap(["Conversations", "会話"]),
        tap(["Removed project thread"], scrolling: true)
      else { continue }
      if notice.waitForExistence(timeout: 20) { return true }
    }
    return false
  }

  /// The button must be there and lead to the list; a tap the simulator drops is tried once more.
  /// The list's rows can be found even while it is closed under the conversation, so the list
  /// counts as open only once the drawer's close control is there too.
  private func backToConversations() -> Bool {
    let listOpen = app.buttons["closeConversationDrawer"]
    var tapped = false
    for _ in 0..<2 {
      if element(["一覧に戻る"], timeout: 10) != nil, tap(["一覧に戻る"]) { tapped = true }
      if tapped, listOpen.waitForExistence(timeout: 15),
        element(["Quarterly planning notes"], timeout: 5) != nil
      {
        return true
      }
    }
    return false
  }

  /// A query the simulator does not answer in time is recorded by XCTest as a failure; inside
  /// `body` it only means the step is retried. The app stopping still fails the test.
  private func tolerant(_ body: () -> Bool) -> Bool {
    let options = XCTExpectedFailure.Options()
    options.isStrict = false
    let done = XCTExpectFailure("The simulator did not answer a query in time", options: options) {
      body()
    }
    if app.state != .runningForeground {
      XCTFail("The app stopped during the tour (state \(app.state.rawValue))")
    }
    return done
  }

  private func open(_ labels: [String], as name: String) -> Bool {
    guard tap(labels, scrolling: true) else { return false }
    sleep(3)
    // A tap that landed but opened nothing leaves the More screen in front.
    guard !app.navigationBars["ワークスペース"].exists, capture(name) else { return false }
    goBack()
    return true
  }

  /// The More screen's navigation bar carries its title, "Workspace" in Japanese; a pushed tile's
  /// bar carries the tile's.
  private func onMore(timeout: TimeInterval = 5) -> Bool {
    let bar = app.navigationBars["ワークスペース"]
    return bar.waitForExistence(timeout: timeout) && bar.isHittable
  }

  private func relaunchToMore() -> Bool {
    app.terminate()
    app.launch()
    guard element(["Conversations", "会話"], timeout: 30) != nil,
      tap(["More", "その他"])
    else { return false }
    return onMore(timeout: 10)
  }

  /// An element whose label is one of `labels` (or starts with one, as a tile's does): the
  /// first hittable one, preferring buttons, since a container can carry the same label.
  private func element(
    _ labels: [String], within scope: XCUIElement? = nil, timeout: TimeInterval = 5
  ) -> XCUIElement? {
    let root: XCUIElement = scope ?? app
    let predicate = NSCompoundPredicate(
      orPredicateWithSubpredicates: labels.flatMap {
        [
          NSPredicate(format: "label == %@", $0),
          NSPredicate(format: "label BEGINSWITH %@", $0 + ","),
        ]
      })
    let any = root.descendants(matching: .any).matching(predicate)
    guard any.firstMatch.waitForExistence(timeout: timeout) else { return nil }
    let buttons = root.descendants(matching: .button).matching(predicate).allElementsBoundByIndex
    let all = any.allElementsBoundByIndex
    return (buttons + all).first(where: { $0.isHittable }) ?? buttons.first ?? all.first
  }

  private func tap(_ labels: [String], within scope: XCUIElement? = nil, scrolling: Bool = false)
    -> Bool
  {
    var hit = element(labels, within: scope, timeout: scrolling ? 2 : 5)
    if scrolling {
      // A tile in the bottom quarter sits under the floating nav, which takes the tap instead.
      let clear = app.frame.minY + app.frame.height * 0.75
      var swipes = 0
      while hit.map({ !$0.isHittable || $0.frame.midY > clear }) ?? true, swipes < 4 {
        app.swipeUp()
        swipes += 1
        hit = element(labels, within: scope, timeout: 1)
      }
    }
    guard let hit else { return false }
    if hit.isHittable {
      hit.tap()
      return true
    }
    // SwiftUI sometimes reports a visible control as not hittable; tap where it is drawn.
    let frame = hit.frame
    guard !frame.isEmpty, app.frame.contains(CGPoint(x: frame.midX, y: frame.midY)) else {
      return false
    }
    hit.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    return true
  }

  private func goBack() {
    let back = app.navigationBars.buttons["BackButton"]
    if back.waitForExistence(timeout: 5), back.isHittable {
      back.tap()
    } else {
      app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
    }
    sleep(1)
  }

  /// A screen whose element tree could not be read is not recorded, so the English check
  /// reports it as not opened instead of counting zero English labels on it.
  @discardableResult
  private func capture(_ name: String) -> Bool {
    let text = app.debugDescription
    guard text.contains("Application") else { return false }
    shown.append(name)
    let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    shot.name = name
    shot.lifetime = .keepAlways
    add(shot)
    let tree = XCTAttachment(string: text)
    tree.name = name
    tree.lifetime = .keepAlways
    add(tree)
    return true
  }

  private func finish() {
    let summary = XCTAttachment(
      string: (["shown:"] + shown + ["", "missed:"] + missed).joined(separator: "\n") + "\n")
    summary.name = "summary"
    summary.lifetime = .keepAlways
    add(summary)
  }
}
