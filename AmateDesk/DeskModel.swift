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
    let settings = DeskSettings.load()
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
