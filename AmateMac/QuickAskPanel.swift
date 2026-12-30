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
    if Self.isPaste(event), pasteImages(.general) { return true }
    return super.performKeyEquivalent(with: event)
  }

  /// Command-V, whatever Caps Lock or the function key add.
  static func isPaste(_ event: NSEvent) -> Bool {
    event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command
      && event.charactersIgnoringModifiers?.lowercased() == "v"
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

  static let width: CGFloat = 600
  private var requestedHeight: CGFloat?

  /// Takes the height SwiftUI measured for the panel's content and applies the latest one on the
  /// next turn of the main queue, so the frame changes only outside layout.
  func requestHeight(_ height: CGFloat) {
    let scheduled = requestedHeight != nil
    requestedHeight = height
    guard !scheduled else { return }
    Task { @MainActor [weak self] in
      guard let self, let height = self.requestedHeight else { return }
      self.requestedHeight = nil
      self.fit(height: height)
    }
  }

  /// Sets the content height, rounded to a whole point, unless it is within half a point of the
  /// current one. Returns whether the frame changed.
  @discardableResult func fit(height: CGFloat) -> Bool {
    let target = height.rounded()
    let current = contentRect(forFrameRect: frame).size
    guard abs(target - current.height) >= 0.5 || current.width != Self.width else { return false }
    setContentSize(NSSize(width: Self.width, height: target))
    return true
  }
}

@MainActor
final class QuickAskWindow: NSObject, NSWindowDelegate {
  let quickAsk: QuickAsk
  /// Opens the welcome window, set once that window exists.
  var showWelcome: () -> Void = {}
  private var panel: QuickAskPanel?
  private let screenPicker: any ScreenPicking
  /// Text from Services, attached when the panel next shows (after signing in, if need be).
  private var pendingSelection: String?

  /// Whether the panel is on screen.
  var isPanelVisible: Bool { panel?.isVisible ?? false }

  init(quickAsk: QuickAsk, screenPicker: any ScreenPicking = ScreenPicker()) {
    self.quickAsk = quickAsk
    self.screenPicker = screenPicker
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
    if let pendingSelection {
      quickAsk.attach(selection: pendingSelection)
      self.pendingSelection = nil
    }
    panel.makeKeyAndOrderFront(nil)
    quickAsk.focusRequest += 1
  }

  func close() {
    panel?.close()
  }

  /// The panel steps aside while the picker is open, so it neither covers the picker nor shows in
  /// a picture of the whole screen, and comes back however the picker ends.
  func addScreen() {
    guard !screenPicker.isPicking, let started = quickAsk.beginCapture() else { return }
    panel?.orderOut(nil)
    screenPicker.pick { [weak self] captured in
      guard let self else { return }
      self.quickAsk.finishCapture(captured, started: started)
      self.panel?.makeKeyAndOrderFront(nil)
      self.quickAsk.focusRequest += 1
    }
  }

  func attach(selection text: String) {
    pendingSelection = text
  }

  func openInBrowser() {
    Task {
      let url = await quickAsk.browserURL()
      NSWorkspace.shared.open(url)
    }
  }

  func makePanel() -> QuickAskPanel {
    let panel = QuickAskPanel(
      contentRect: NSRect(x: 0, y: 0, width: QuickAskPanel.width, height: 80),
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
      switch PastedImages.read(pasteboard) {
      case .nothing:
        return false
      case .files(let urls):
        for url in urls { Task { await self.quickAsk.attachImage(fileAt: url) } }
      case .data(let data):
        Task { await self.quickAsk.attachImage(data, name: "image") }
      }
      return true
    }
    let content = QuickAskView(
      quickAsk: quickAsk, close: { [weak self] in self?.close() },
      openInBrowser: { [weak self] in self?.openInBrowser() },
      addScreen: { [weak self] in self?.addScreen() }
    )
    // The content's own height, whatever the window's, passed to the panel to apply after layout.
    .fixedSize(horizontal: false, vertical: true)
    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { [weak panel] in panel?.requestHeight($0) }
    .frame(maxHeight: .infinity, alignment: .top)
    // A plain content view holds the hosting view by its autoresizing mask. As the window's own
    // content view, or with sizing options, the hosting view sets the window's size limits while
    // constraints are updated, and the window resized itself during layout until AppKit threw.
    let hosting = NSHostingView(rootView: content)
    hosting.sizingOptions = []
    // The title bar is transparent and hidden, but SwiftUI would still keep its height clear as a
    // safe area, leaving an empty band above the field.
    hosting.safeAreaRegions = []
    let container = NSView(frame: NSRect(x: 0, y: 0, width: QuickAskPanel.width, height: 80))
    hosting.frame = container.bounds
    hosting.translatesAutoresizingMaskIntoConstraints = true
    hosting.autoresizingMask = [.width, .height]
    container.addSubview(hosting)
    panel.contentView = container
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

/// What Command-V attaches: image files copied in Finder, or image data when no text is copied
/// with it (text is pasted into the field as usual). The contents are read only when the
/// pasteboard's types say there is an image.
enum PastedImages {
  enum Content: Equatable {
    case nothing
    case files([URL])
    case data(Data)
  }

  static func read(_ pasteboard: NSPasteboard) -> Content {
    let types = pasteboard.types ?? []
    if types.contains(.fileURL) {
      let urls =
        pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
      // Judged by the name, so an image file that cannot be read is still taken and reported.
      let images = urls.filter { UTType(filenameExtension: $0.pathExtension)?.conforms(to: .image) == true }
      if !images.isEmpty { return .files(images) }
    }
    if types.contains(.string) { return .nothing }
    for type in [NSPasteboard.PasteboardType.png, .tiff] where types.contains(type) {
      if let data = pasteboard.data(forType: type) { return .data(data) }
    }
    return .nothing
  }
}
