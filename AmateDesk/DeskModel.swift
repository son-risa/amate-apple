import AppKit
import ApplicationServices
import CoreGraphics
import Observation

/// What the menu shows and what AMATE is told: desk's permissions and whether the agent may run.
@MainActor
@Observable
final class DeskModel {
  private(set) var permissions: DeskPermissions?
  private(set) var failure: DeskFailure?
  private(set) var allowedInBackground = false
  private(set) var backgroundFailure: String?
  private(set) var settings: DeskSettings
  /// The listed app's name while a step runs.
  var reading: String?
  /// The agent's runner. It keeps a stop's pause even when the settings file could not be written.
  var runner: DeskRunner?
  /// Set when the runner paused; the file may not say so.
  var pauseHeld = false
  var isPaused: Bool { settings.paused || pauseHeld }
  private let settingsURL: URL

  init(settingsURL: URL = DeskSettings.defaultURL) {
    self.settingsURL = settingsURL
    settings = DeskSettings.load(from: settingsURL)
  }

  enum Choice: Equatable {
    case add(AppList.Entry)
    /// Allowed after the person confirms the warning.
    case warn(AppList.Entry)
    case refuse(String)
  }

  /// What choosing the app at `url` would do. Bundle IDs are read from the app itself.
  static func choice(forAppAt url: URL) -> Choice {
    guard let bundle = Bundle(url: url) else { return .refuse(String(localized: "This is not an app.")) }
    let name =
      (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
      ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String) ?? url.deletingPathExtension().lastPathComponent
    switch AppList.refusal(for: bundle.bundleIdentifier) {
    case .noBundleID?:
      return .refuse(String(localized: "This app has no bundle ID, so AMATE Desk cannot tell it apart."))
    case .neverListed?:
      return .refuse(String(localized: "AMATE Desk never lets AMATE read \(name)."))
    case nil:
      let entry = AppList.Entry(name: name, bundleID: bundle.bundleIdentifier ?? "", path: url.standardizedFileURL.path)
      return AppList.needsWarning(entry.bundleID) ? .warn(entry) : .add(entry)
    }
  }

  func add(_ entry: AppList.Entry) {
    reloadSettings()
    try? settings.apps.add(entry)
    saveSettings()
  }

  func remove(bundleID: String) {
    reloadSettings()
    settings.apps.remove(bundleID: bundleID)
    saveSettings()
  }

  /// Only here, in AMATE Desk's own window or menu, does a pause end.
  func resume() async {
    reloadSettings()
    settings.paused = false
    saveSettings()
    pauseHeld = false
    await runner?.resume()
  }

  /// The agent's runner writes the pause; read it again before showing or changing anything.
  func reloadSettings() {
    settings = DeskSettings.load(from: settingsURL)
  }

  private func saveSettings() {
    try? settings.save(to: settingsURL)
  }

  static var appVersion: String {
    (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? ""
  }

  func refresh() async {
    allowedInBackground = BackgroundAgent.isAllowed
    do {
      permissions = try await DeskProcess.permissions()
      failure = nil
    } catch {
      permissions = nil
      failure = error as? DeskFailure ?? .unreadable
    }
  }

  func status() async -> DeskStatus {
    await refresh()
    reloadSettings()
    return DeskStatus(
      linkVersion: DeskLink.version, appVersion: Self.appVersion, permissions: permissions,
      runsInBackground: allowedInBackground, paused: settings.paused,
      listedApps: settings.apps.entries.map { .init(name: $0.name, bundleID: $0.bundleID) })
  }

  /// Shows the system's requests for Accessibility and Screen Recording. desk is started by this app,
  /// so macOS attributes desk's use of them to this app.
  func askForPermissions() async {
    // The value of kAXTrustedCheckOptionPrompt, which Swift 6 imports as a mutable global.
    _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    _ = CGRequestScreenCaptureAccess()
    await refresh()
  }

  /// Registers the agent. macOS may ask the person to allow it in Login Items first.
  func allowInBackground() {
    guard BackgroundAgent.isInApplications() else {
      backgroundFailure = String(localized: "Move AMATE Desk to the Applications folder first.")
      return
    }
    do {
      try BackgroundAgent.register()
      backgroundFailure = nil
    } catch {
      backgroundFailure = String(localized: "Allow AMATE Desk in System Settings > General > Login Items.")
      BackgroundAgent.openLoginItems()
    }
    allowedInBackground = BackgroundAgent.isAllowed
  }

  func openPrivacySettings() {
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
      NSWorkspace.shared.open(url)
    }
  }
}
