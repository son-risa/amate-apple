import Carbon.HIToolbox
import Foundation
import Observation

/// The shortcut that opens the quick request panel from any app. RegisterEventHotKey needs no
/// Accessibility or Input Monitoring permission, unlike watching key events globally.
@MainActor
@Observable
final class HotKey {
  enum Choice: String, CaseIterable, Identifiable {
    case optionCommandA
    case controlOptionCommandA
    case optionSpace

    var id: String { rawValue }

    var label: String {
      switch self {
      case .optionCommandA: "⌥⌘A"
      case .controlOptionCommandA: "⌃⌥⌘A"
      case .optionSpace: "⌥Space"
      }
    }

    fileprivate var keyCode: UInt32 { UInt32(self == .optionSpace ? kVK_Space : kVK_ANSI_A) }

    fileprivate var modifiers: UInt32 {
      switch self {
      case .optionCommandA: UInt32(optionKey | cmdKey)
      case .controlOptionCommandA: UInt32(controlKey | optionKey | cmdKey)
      case .optionSpace: UInt32(optionKey)
      }
    }
  }

  static let defaultsKey = "quickAskShortcut"

  private(set) var choice: Choice
  private(set) var failure: String?
  @ObservationIgnored var onPress: () -> Void = {}
  @ObservationIgnored private let defaults: UserDefaults
  /// Registers with the system unless replaced, as the tests do, so they hold no real shortcut.
  @ObservationIgnored private let registrar: ((Choice) -> OSStatus)?
  @ObservationIgnored private var registered = false
  @ObservationIgnored private var hotKeyRef: EventHotKeyRef?
  @ObservationIgnored private var handlerRef: EventHandlerRef?

  init(defaults: UserDefaults = .standard, registrar: ((Choice) -> OSStatus)? = nil) {
    self.defaults = defaults
    self.registrar = registrar
    choice = defaults.string(forKey: Self.defaultsKey).flatMap(Choice.init(rawValue:)) ?? .optionCommandA
  }

  func select(_ choice: Choice) {
    self.choice = choice
    defaults.set(choice.rawValue, forKey: Self.defaultsKey)
    if registered { register() }
  }

  func register() {
    registered = true
    releaseHotKey()
    let status: OSStatus
    if let registrar {
      status = registrar(choice)
    } else {
      installHandler()
      var ref: EventHotKeyRef?
      status = RegisterEventHotKey(
        choice.keyCode, choice.modifiers, EventHotKeyID(signature: 0x414D_5445, id: 1), GetApplicationEventTarget(),
        0, &ref)
      hotKeyRef = status == OSStatus(noErr) ? ref : nil
    }
    failure = Self.failureMessage(status, label: choice.label)
  }

  func unregister() {
    registered = false
    releaseHotKey()
    if let handlerRef {
      RemoveEventHandler(handlerRef)
      self.handlerRef = nil
    }
  }

  private func releaseHotKey() {
    if let hotKeyRef {
      UnregisterEventHotKey(hotKeyRef)
      self.hotKeyRef = nil
    }
  }

  static func failureMessage(_ status: OSStatus, label: String) -> String? {
    switch status {
    case OSStatus(noErr): nil
    case OSStatus(eventHotKeyExistsErr):
      String(localized: "Another app already uses \(label). Choose another shortcut in the menu.")
    default:
      String(localized: "The shortcut \(label) could not be set (error \(Int(status))).")
    }
  }

  private func installHandler() {
    guard handlerRef == nil else { return }
    var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, userData in
        guard let userData else { return OSStatus(eventNotHandledErr) }
        let hotKey = Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue()
        // The application event target calls back on the main thread.
        MainActor.assumeIsolated { hotKey.onPress() }
        return OSStatus(noErr)
      }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
  }
}
