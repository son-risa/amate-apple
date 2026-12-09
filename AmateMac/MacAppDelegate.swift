import AppKit

/// Owns the account and the shortcut. Opens the welcome window when the menu bar icon may be out of
/// sight: when AMATE is opened again while it runs, and at launch without a saved session.
@MainActor
final class MacAppDelegate: NSObject, NSApplicationDelegate {
  let account: MacAccount
  let hotKey: HotKey
  private let isTestHost: Bool
  private let showWelcome: @MainActor @Sendable () -> Void
  private let showQuickAsk: @MainActor @Sendable () -> Void
  private let attachSelection: @MainActor @Sendable (String) -> Void
  private var servicesProvider: ServicesProvider?

  // Nonisolated because NSObject's init() is; NSApplicationDelegateAdaptor makes the delegate on the main thread.
  nonisolated init(
    account: MacAccount, hotKey: HotKey, isTestHost: Bool, showWelcome: @escaping @MainActor @Sendable () -> Void,
    showQuickAsk: @escaping @MainActor @Sendable () -> Void = {},
    attachSelection: @escaping @MainActor @Sendable (String) -> Void = { _ in }
  ) {
    self.account = account
    self.hotKey = hotKey
    self.isTestHost = isTestHost
    self.showWelcome = showWelcome
    self.showQuickAsk = showQuickAsk
    self.attachSelection = attachSelection
    super.init()
  }

  nonisolated override convenience init() {
    let (account, hotKey, welcome, quickAsk) = MainActor.assumeIsolated {
      let account = MacAccount.configured()
      let hotKey = HotKey()
      let quickAsk = QuickAskWindow(quickAsk: QuickAsk(account: account))
      let welcome = WelcomeWindow(account: account, hotKey: hotKey) {
        quickAsk.show()
      }
      quickAsk.showWelcome = { welcome.show() }
      return (account, hotKey, welcome, quickAsk)
    }
    self.init(
      account: account, hotKey: hotKey,
      isTestHost: ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil,
      showWelcome: { welcome.show() }, showQuickAsk: { quickAsk.show() },
      attachSelection: { quickAsk.quickAsk.attach(selection: $0) })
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

  /// Services > Ask AMATE: the panel opens with the selected text attached.
  func askAbout(_ text: String) {
    guard case .signedIn = account.status else { return showWelcome() }
    showQuickAsk()
    attachSelection(text)
  }

  /// Finder sends this when the running app is opened again. A menu bar app has no window to bring
  /// forward, so without this nothing visible would happen.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showWelcome()
    return false
  }
}
