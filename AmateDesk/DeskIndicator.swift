import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Shown in the top right corner of the screen while a step runs: which app AMATE is reading, and a
/// button that stops it. It has no setting to hide it, and it is left out of screen pictures so it
/// never shows up in what AMATE reads.
@MainActor
final class DeskIndicator {
  private(set) var panel: NSPanel?
  let stop: () -> Void

  init(stop: @escaping () -> Void) {
    self.stop = stop
  }

  func show(_ appName: String) {
    let panel = panel ?? makePanel()
    panel.contentView = NSHostingView(rootView: IndicatorView(appName: appName, stop: stop))
    panel.setContentSize(panel.contentView?.fittingSize ?? NSSize(width: 300, height: 44))
    // NSScreen.main can be nil; the indicator must still go to a corner, not to (0, 0).
    if let screen = NSScreen.main ?? NSScreen.screens.first {
      let frame = screen.visibleFrame
      panel.setFrameTopLeftPoint(NSPoint(x: frame.maxX - panel.frame.width - 16, y: frame.maxY - 16))
    }
    panel.orderFrontRegardless()
    self.panel = panel
  }

  func hide() {
    panel?.orderOut(nil)
  }

  private func makePanel() -> NSPanel {
    let panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 300, height: 44), styleMask: [.nonactivatingPanel, .hudWindow, .utilityWindow],
      backing: .buffered, defer: false)
    panel.level = .statusBar
    panel.sharingType = .none
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    panel.hidesOnDeactivate = false
    panel.isReleasedWhenClosed = false
    return panel
  }
}

private struct IndicatorView: View {
  let appName: String
  let stop: () -> Void

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: "eye")
      Text("AMATE is reading \(appName)")
      Button("Stop Reading", action: stop)
        .keyboardShortcut(.cancelAction)
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
  }
}

/// ⌃⌥⌘. stops the running step from any app. RegisterEventHotKey needs no Accessibility or Input
/// Monitoring permission, and it is separate from desk's own event watching.
@MainActor
final class DeskStopKey {
  static let label = "⌃⌥⌘."
  private(set) var status = OSStatus(noErr)
  private var hotKeyRef: EventHotKeyRef?
  private var handlerRef: EventHandlerRef?
  let onPress: () -> Void

  init(onPress: @escaping () -> Void) {
    self.onPress = onPress
  }

  /// Whether the key now stops a step; false when either part could not be set.
  var isRegistered: Bool { hotKeyRef != nil }

  func register() {
    guard hotKeyRef == nil else { return }
    var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    status = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, userData in
        guard let userData else { return OSStatus(eventNotHandledErr) }
        let key = Unmanaged<DeskStopKey>.fromOpaque(userData).takeUnretainedValue()
        // The application event target calls back on the main thread.
        MainActor.assumeIsolated { key.onPress() }
        return OSStatus(noErr)
      }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
    guard status == OSStatus(noErr) else {
      handlerRef = nil
      return
    }
    var ref: EventHotKeyRef?
    status = RegisterEventHotKey(
      UInt32(kVK_ANSI_Period), UInt32(controlKey | optionKey | cmdKey), EventHotKeyID(signature: 0x414D_4453, id: 1),
      GetApplicationEventTarget(), 0, &ref)
    guard status == OSStatus(noErr) else {
      unregister()
      return
    }
    hotKeyRef = ref
  }

  func unregister() {
    if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
    if let handlerRef { RemoveEventHandler(handlerRef) }
    hotKeyRef = nil
    handlerRef = nil
  }
}
