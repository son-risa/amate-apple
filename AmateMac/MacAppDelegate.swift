import AppKit
import os

/// Owns the account and the shortcut. Opens the welcome window when the menu bar icon may be out of
/// sight: when AMATE is opened again while it runs, and at launch without a saved session.
@MainActor
final class MacAppDelegate: NSObject, NSApplicationDelegate {
  let account: MacAccount
  let hotKey: HotKey
  /// How AMATE Desk stands, for the menu; the quick request panel offers the tool from the same one.
  let desk: DeskLinkClient
  /// Why AMATE Desk is not offered to the assistant: the record of steps could not be opened.
  let deskJournalFailure: String?
  private let isTestHost: Bool
  private let showWelcome: @MainActor @Sendable () -> Void
  private let showQuickAsk: @MainActor @Sendable () -> Void
  private let attachSelection: @MainActor @Sendable (String) -> Void
  private var servicesProvider: ServicesProvider?

  // Nonisolated because NSObject's init() is; NSApplicationDelegateAdaptor makes the delegate on the main thread.
  nonisolated init(
    account: MacAccount, hotKey: HotKey, desk: DeskLinkClient? = nil, deskJournalFailure: String? = nil, isTestHost: Bool,
    showWelcome: @escaping @MainActor @Sendable () -> Void,
    showQuickAsk: @escaping @MainActor @Sendable () -> Void = {},
    attachSelection: @escaping @MainActor @Sendable (String) -> Void = { _ in }
  ) {
    self.account = account
    self.hotKey = hotKey
    // The tests make the delegate on the main thread, as AppKit does.
    self.desk = desk ?? MainActor.assumeIsolated { DeskLinkClient() }
    self.deskJournalFailure = deskJournalFailure
    self.isTestHost = isTestHost
    self.showWelcome = showWelcome
    self.showQuickAsk = showQuickAsk
    self.attachSelection = attachSelection
    super.init()
  }

  nonisolated override convenience init() {
    let isTestHost = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    let (account, hotKey, desk, journalFailure, welcome, quickAsk) = MainActor.assumeIsolated {
      let account = MacAccount.configured()
      let hotKey = HotKey()
      let desk = DeskLinkClient()
      let ask = QuickAsk(account: account)
      // Opening the journal closes steps a previous launch left open. The test host keeps none.
      var journal: DeskJournal?
      var journalFailure: String?
      if !isTestHost {
        do {
          journal = try DeskJournal()
        } catch {
          Logger(subsystem: DeskLink.amateBundleIdentifier, category: "desk")
            .error("The record of steps could not be opened: \(String(describing: error), privacy: .public)")
          journalFailure = String(localized: "AMATE Desk is not offered: this Mac's record of steps could not be opened.")
        }
      }
      ask.desk = DeskSteps(link: desk, journal: journal)
      let quickAsk = QuickAskWindow(quickAsk: ask)
      let welcome = WelcomeWindow(account: account, hotKey: hotKey) {
        quickAsk.show()
      }
      quickAsk.showWelcome = { welcome.show() }
      return (account, hotKey, desk, journalFailure, welcome, quickAsk)
    }
    self.init(
      account: account, hotKey: hotKey, desk: desk, deskJournalFailure: journalFailure, isTestHost: isTestHost,
      showWelcome: { welcome.show() }, showQuickAsk: { quickAsk.show() },
      attachSelection: { quickAsk.attach(selection: $0) })
  }

  /// The sign-in at launch, kept so the tests can wait for it.
  private(set) var restoreTask: Task<Void, Never>?

  static func opensWelcomeAtLaunch(hasSession: Bool) -> Bool {
    !hasSession
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    // As the unit tests' host, the app stays offline whatever the keychain holds.
    guard !isTestHost else { return }
    hotKey.onPress = { [weak self] in self?.ask() }
    hotKey.register()
    let services = ServicesProvider { [weak self] in self?.askAbout($0) }
    servicesProvider = services
    NSApp.servicesProvider = services
    NSUpdateDynamicServices()
    let shownAtLaunch = Self.opensWelcomeAtLaunch(hasSession: account.client.hasSession)
    if shownAtLaunch { showWelcome() }
    restoreTask = Task {
      await account.restore()
      // A saved session that has expired turns out signed out only after /me answers.
      if !shownAtLaunch && account.status == .signedOut { showWelcome() }
    }
  }

  func applicationWillTerminate(_ notification: Notification) {
    hotKey.unregister()
  }

  /// The shortcut and the menu open the quick request panel; signed out, the welcome window instead.
  func ask() {
    if case .signedIn = account.status {
      showQuickAsk()
    } else {
      showWelcome()
    }
  }

  /// Services > Ask AMATE: the panel opens with the selected text attached. Signed out, the text
  /// waits for the panel to open after signing in.
  func askAbout(_ text: String) {
    attachSelection(text)
    ask()
  }

  /// Finder sends this when the running app is opened again. A menu bar app has no window to bring
  /// forward, so without this nothing visible would happen.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showWelcome()
    return false
  }
}
