import AppKit

/// Owns the account and opens the welcome window when the menu bar icon may be out of sight:
/// when AMATE is opened again while it runs, and at launch without a saved session.
@MainActor
final class MacAppDelegate: NSObject, NSApplicationDelegate {
  let account: MacAccount
  private let isTestHost: Bool
  private let showWelcome: @MainActor @Sendable () -> Void

  // Nonisolated because NSObject's init() is; NSApplicationDelegateAdaptor makes the delegate on the main thread.
  nonisolated init(account: MacAccount, isTestHost: Bool, showWelcome: @escaping @MainActor @Sendable () -> Void) {
    self.account = account
    self.isTestHost = isTestHost
    self.showWelcome = showWelcome
    super.init()
  }

  nonisolated override convenience init() {
    let (account, window) = MainActor.assumeIsolated {
      let account = MacAccount.configured()
      return (account, WelcomeWindow(account: account))
    }
    self.init(
      account: account,
      isTestHost: ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil,
      showWelcome: { window.show() })
  }

  static func opensWelcomeAtLaunch(hasSession: Bool, isTestHost: Bool) -> Bool {
    !hasSession && !isTestHost
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    // As the unit tests' host, the app stays offline whatever the keychain holds.
    guard !isTestHost else { return }
    if Self.opensWelcomeAtLaunch(hasSession: account.client.hasSession, isTestHost: isTestHost) {
      showWelcome()
    }
    Task { await account.restore() }
  }

  /// Finder sends this when the running app is opened again. A menu bar app has no window to bring
  /// forward, so without this nothing visible would happen.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showWelcome()
    return false
  }
}
