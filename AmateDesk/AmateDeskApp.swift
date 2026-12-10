import AppKit
import SwiftUI

@main
struct AmateDeskApp: App {
  @NSApplicationDelegateAdaptor(DeskAppDelegate.self) private var delegate

  var body: some Scene {
    MenuBarExtra("AMATE Desk", systemImage: "macwindow") {
      DeskMenu(model: delegate.model, delegate: delegate)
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
  private var runner: DeskRunner?
  private var indicator: DeskIndicator?
  private var stopKey: DeskStopKey?
  private var appsWindow: NSWindow?

  // Nonisolated because NSObject's init() is; NSApplicationDelegateAdaptor makes the delegate on the main thread.
  nonisolated override init() {
    model = MainActor.assumeIsolated { DeskModel() }
    super.init()
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
    if BackgroundAgent.isRunningAsAgent {
      let model = model
      // The delegate lives as long as the app, so the runner may hold it.
      let runner = DeskRunner(
        onActivity: { name in
          Task { @MainActor in self.showActivity(name) }
        },
        onPause: { Task { @MainActor in model.pauseHeld = true } })
      self.runner = runner
      model.runner = runner
      let (indicator, stopKey) = Self.stopControls(runner: runner, model: model)
      self.indicator = indicator
      self.stopKey = stopKey
      stopKey.register()
      model.stopKeyWorks = stopKey.isRegistered
      listener = DeskLinkListener(team: DeskLink.team, runner: runner) { await model.status() }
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

  /// The menu's stop.
  func stopStep() {
    Task { await Self.stop(runner: runner, model: model) }
  }

  /// The indicator's button, the stop key and the menu all stop through here.
  static func stop(runner: DeskRunner?, model: DeskModel) async {
    await runner?.stop()
    model.reloadSettings()
  }

  /// The indicator and the stop key, each wired to `stop(runner:model:)`.
  static func stopControls(runner: DeskRunner, model: DeskModel) -> (DeskIndicator, DeskStopKey) {
    let stop = { _ = Task { await Self.stop(runner: runner, model: model) } }
    return (DeskIndicator(stop: stop), DeskStopKey(onPress: stop))
  }

  func showApps() {
    model.reloadSettings()
    let window =
      appsWindow
      ?? NSWindow(contentViewController: NSHostingController(rootView: AppsView(model: model)))
    window.title = String(localized: "Apps AMATE May Read")
    window.isReleasedWhenClosed = false
    appsWindow = window
    NSApp.activate()
    window.makeKeyAndOrderFront(nil)
  }

  private func showActivity(_ name: String?) {
    model.reading = name
    if let name { indicator?.show(name) } else { indicator?.hide() }
  }
}

private struct DeskMenu: View {
  let model: DeskModel
  let delegate: DeskAppDelegate

  var body: some View {
    Text("AMATE Desk \(DeskModel.appVersion)")
    Divider()
    if let permissions = model.permissions {
      row("Accessibility", permissions.accessibility)
      row("Screen Recording", permissions.screenRecording)
    } else {
      Text("Could not read the permissions.")
    }
    row("Allowed in the Background", model.allowedInBackground)
    if let failure = model.backgroundFailure {
      Text(verbatim: failure)
    }
    Divider()
    if let reading = model.reading {
      if model.stopKeyWorks {
        Button("Stop Reading \(reading) (\(DeskStopKey.label))") { delegate.stopStep() }
      } else {
        Button("Stop Reading \(reading)") { delegate.stopStep() }
      }
    }
    if model.isPaused {
      Text("Paused after a stop")
      Button("Resume") { Task { await model.resume() } }
    }
    if let failure = model.saveFailure {
      Text(verbatim: failure)
    }
    Button("Apps AMATE May Read…") { delegate.showApps() }
    Divider()
    Button("Ask for Permissions…") { Task { await model.askForPermissions() } }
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
