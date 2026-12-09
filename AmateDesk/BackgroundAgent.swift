import AppKit
import ServiceManagement

/// AMATE Desk runs as a launchd agent (Contents/Library/LaunchAgents, written when the app is built),
/// so the Mach service AMATE looks up is there whenever the person is logged in. macOS asks the
/// person to allow it under System Settings > General > Login Items.
enum BackgroundAgent {
  static var service: SMAppService { SMAppService.agent(plistName: "\(DeskLink.agentLabel).plist") }

  /// The agent's property list starts the app with this argument; opened from Finder, it has none.
  static let agentArgument = "--agent"

  static var isRunningAsAgent: Bool { CommandLine.arguments.dropFirst().contains(agentArgument) }

  /// Registering from Downloads would point launchd at a copy that the person then moves.
  static func isInApplications(_ bundleURL: URL = Bundle.main.bundleURL) -> Bool {
    let path = bundleURL.standardizedFileURL.path
    return path.hasPrefix("/Applications/") || path.hasPrefix(NSHomeDirectory() + "/Applications/")
  }

  static var isAllowed: Bool { service.status == .enabled }

  static func register() throws {
    try service.register()
  }

  static func unregister() async throws {
    try await service.unregister()
  }

  static func openLoginItems() {
    SMAppService.openSystemSettingsLoginItems()
  }
}
