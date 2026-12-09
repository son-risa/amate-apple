import AppKit
import SwiftUI

/// A floating panel that takes the keyboard without making AMATE the active app, so the app in
/// front stays in front with its selection.
final class QuickAskPanel: NSPanel {
  override var canBecomeKey: Bool { true }

  override func cancelOperation(_ sender: Any?) {
    close()
  }

  /// Keeps the top edge in place while the reply makes the panel taller.
  override func setContentSize(_ size: NSSize) {
    let top = frame.maxY
    super.setContentSize(size)
    setFrameTopLeftPoint(NSPoint(x: frame.minX, y: top))
  }
}

@MainActor
final class QuickAskWindow: NSObject, NSWindowDelegate {
  let quickAsk: QuickAsk
  /// Opens the welcome window, set once that window exists.
  var showWelcome: () -> Void = {}
  private var panel: QuickAskPanel?

  init(quickAsk: QuickAsk) {
    self.quickAsk = quickAsk
    super.init()
    quickAsk.onSignedOut = { [weak self] in
      self?.close()
      self?.showWelcome()
    }
  }

  /// However the panel closes (Esc, the menu, signing out), the reply stops being read.
  func windowWillClose(_ notification: Notification) {
    quickAsk.stopReading()
  }

  func show() {
    let panel = self.panel ?? makePanel()
    self.panel = panel
    if !panel.isVisible {
      quickAsk.startOver()
      place(panel)
    }
    panel.makeKeyAndOrderFront(nil)
    quickAsk.focusRequest += 1
  }

  func close() {
    panel?.close()
  }

  func openInBrowser() {
    Task {
      let url = await quickAsk.browserURL()
      NSWorkspace.shared.open(url)
    }
  }

  private func makePanel() -> QuickAskPanel {
    let panel = QuickAskPanel(
      contentRect: NSRect(x: 0, y: 0, width: 600, height: 80),
      styleMask: [.nonactivatingPanel, .titled, .closable, .fullSizeContentView], backing: .buffered, defer: true)
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
      panel.standardWindowButton(button)?.isHidden = true
    }
    panel.isFloatingPanel = true
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.isMovableByWindowBackground = true
    panel.isReleasedWhenClosed = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.delegate = self
    let controller = NSHostingController(
      rootView: QuickAskView(
        quickAsk: quickAsk, close: { [weak self] in self?.close() },
        openInBrowser: { [weak self] in self?.openInBrowser() }))
    controller.sizingOptions = [.preferredContentSize]
    panel.contentViewController = controller
    return panel
  }

  /// Near the top of the screen with the mouse, centred, as a search field would be.
  private func place(_ panel: NSPanel) {
    let mouse = NSEvent.mouseLocation
    guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return }
    let area = screen.visibleFrame
    panel.setFrameTopLeftPoint(
      NSPoint(x: area.midX - panel.frame.width / 2, y: area.maxY - area.height * 0.2))
  }
}
