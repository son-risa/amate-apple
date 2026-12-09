import AppKit

/// The Services menu item "Ask AMATE" (NSServices in Info.plist), which hands over the text
/// selected in another app without any permission to read other apps.
@MainActor
final class ServicesProvider: NSObject {
  private let receive: @MainActor (String) -> Void

  init(receive: @escaping @MainActor (String) -> Void) {
    self.receive = receive
  }

  /// The selector is NSMessage in Info.plist.
  @objc func askAMATE(
    _ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>
  ) {
    guard let text = pasteboard.string(forType: .string),
      !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    else {
      error.pointee = String(localized: "No text was selected.") as NSString
      return
    }
    receive(text)
  }
}
