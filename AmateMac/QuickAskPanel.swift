import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// A floating panel that takes the keyboard without making AMATE the active app, so the app in
/// front stays in front with its selection.
final class QuickAskPanel: NSPanel {
  /// Takes Command-V when the pasteboard holds an image; text is left to the field.
  var pasteImages: @MainActor (NSPasteboard) -> Bool = { _ in false }

  override var canBecomeKey: Bool { true }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
      event.charactersIgnoringModifiers == "v", pasteImages(.general)
    {
      return true
    }
    return super.performKeyEquivalent(with: event)
  }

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
    panel.pasteImages = { [weak self] pasteboard in
      guard let self else { return false }
      let images = PastedImages.read(pasteboard)
      for image in images {
        Task { await self.quickAsk.attachImage(image.data, name: image.name) }
      }
      return !images.isEmpty
    }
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

/// The images Command-V attaches: image files copied in Finder, or image data when no text is
/// copied with it (text is pasted into the field as usual).
enum PastedImages {
  static func read(_ pasteboard: NSPasteboard) -> [(data: Data, name: String)] {
    let options: [NSPasteboard.ReadingOptionKey: Any] = [
      .urlReadingFileURLsOnly: true, .urlReadingContentsConformToTypes: [UTType.image.identifier],
    ]
    let files = pasteboard.readObjects(forClasses: [NSURL.self], options: options) as? [URL] ?? []
    let fromFiles = files.compactMap { url in (try? Data(contentsOf: url)).map { (data: $0, name: url.lastPathComponent) } }
    if !fromFiles.isEmpty { return fromFiles }
    if pasteboard.string(forType: .string) != nil { return [] }
    for type in [NSPasteboard.PasteboardType.png, .tiff] {
      if let data = pasteboard.data(forType: type) { return [(data, "image")] }
    }
    return []
  }
}
