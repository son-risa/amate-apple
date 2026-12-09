import AppKit
import SwiftUI

@main
struct AmateDeskApp: App {
  @NSApplicationDelegateAdaptor(DeskAppDelegate.self) private var delegate

  var body: some Scene {
    MenuBarExtra("AMATE Desk", systemImage: "macwindow") {
      DeskMenu(model: delegate.model)
    }
    .menuBarExtraStyle(.menu)
  }
}

/// Started by launchd (the agent), it answers AMATE. Opened from Finder, it sets the agent up; once
/// the agent is allowed it says so and quits, so only the agent's icon stays in the menu bar.
@MainActor
final class DeskAppDelegate: NSObject, NSApplicationDelegate {
  let model: DeskModel
  private var listener: DeskLinkListener?

  // Nonisolated because NSObject's init() is; NSApplicationDelegateAdaptor makes the delegate on the main thread.
  nonisolated override init() {
    model = MainActor.assumeIsolated { DeskModel() }
    super.init()
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
    if BackgroundAgent.isRunningAsAgent {
      let model = model
      listener = DeskLinkListener(team: DeskLink.team) { await model.status() }
      listener?.start()
    } else if BackgroundAgent.isAllowed {
      let alert = NSAlert()
      alert.messageText = String(localized: "AMATE Desk is running in the menu bar.")
      alert.runModal()
      NSApp.terminate(nil)
      return
    }
    Task { await model.refresh() }
  }
}

private struct DeskMenu: View {
  let model: DeskModel

  var body: some View {
    Text("AMATE Desk \(DeskModel.appVersion)")
    Divider()
    if let permissions = model.permissions {
      row("Accessibility", permissions.accessibility)
      row("Screen Recording", permissions.screenRecording)
      row("Input Monitoring", permissions.inputMonitoring)
    } else {
      Text("Could not read the permissions.")
    }
    row("Allowed in the Background", model.allowedInBackground)
    if let failure = model.backgroundFailure {
      Text(verbatim: failure)
    }
    Divider()
    Button("Ask for Permissions…") { Task { await model.refresh(asking: true) } }
    Button("Open Privacy & Security Settings") { model.openPrivacySettings() }
    if !model.allowedInBackground {
      Button("Allow in the Background") { model.allowInBackground() }
    }
    Button("Check Again") { Task { await model.refresh() } }
    Divider()
    Button("Quit AMATE Desk") { NSApplication.shared.terminate(nil) }
      .keyboardShortcut("q")
  }

  private func row(_ title: LocalizedStringKey, _ on: Bool) -> some View {
    Label(title, systemImage: on ? "checkmark.circle.fill" : "circle")
  }
}
