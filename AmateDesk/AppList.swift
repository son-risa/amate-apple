import Foundation

/// The apps the person let AMATE read. Each keeps the path it had when chosen, so a step goes to that
/// copy and not to another app that happens to share its bundle ID. Only AMATE Desk's own window
/// changes the list; AMATE has no way to add to it.
struct AppList: Codable, Equatable, Sendable {
  struct Entry: Codable, Equatable, Sendable {
    var name: String
    var bundleID: String
    var path: String
  }

  enum Refusal: Error, Equatable {
    /// Built into AMATE Desk: the app can change settings, run commands, open any app or file, or
    /// holds secrets. The list in `AppList.neverListed` changes only by a pull request.
    case neverListed
    case noBundleID
  }

  private(set) var entries: [Entry] = []

  static let neverListed: Set<String> = [
    DeskLink.amateBundleIdentifier,
    DeskLink.deskBundleIdentifier,
    "com.apple.systempreferences",
    "com.apple.Terminal",
    "com.googlecode.iterm2",
    "dev.warp.Warp-Stable",
    "com.mitchellh.ghostty",
    "net.kovidgoyal.kitty",
    "org.alacritty",
    "com.github.wez.wezterm",
    "com.apple.ActivityMonitor",
    "com.apple.keychainaccess",
    "com.apple.Passwords",
    "com.1password.1password",
    "com.agilebits.onepassword7",
    "com.bitwarden.desktop",
    "org.keepassxc.keepassxc",
    "org.keepassx.keepassxc",
    "com.lastpass.lastpassmacdesktop",
    "com.lastpass.lastpassforsafari",
    "in.sinew.Enpass-Desktop.App",
    "in.sinew.Enpass-Desktop",
    "me.proton.pass.electron",
    "me.proton.pass.catalyst",
    "com.dashlane.dashlanephonefinal",
    "com.apple.ScriptEditor2",
    "com.apple.Automator",
    "com.apple.finder",
    "com.apple.shortcuts",
  ]

  /// Allowed, with a warning when chosen: what they show can carry instructions, and they can send
  /// things out.
  static let warned: Set<String> = [
    "com.apple.Safari",
    "com.google.Chrome",
    "org.mozilla.firefox",
    "com.microsoft.edgemac",
    "company.thebrowser.Browser",
    "com.apple.mail",
    "com.microsoft.Outlook",
    "com.apple.MobileSMS",
    "com.tinyspeck.slackmacgap",
    "com.microsoft.teams2",
    "jp.naver.line.mac",
  ]

  /// Nil when the app may be listed.
  static func refusal(for bundleID: String?) -> Refusal? {
    guard let bundleID, !bundleID.isEmpty else { return .noBundleID }
    // Bundle IDs are matched without regard to case, as desk matches them.
    let lowered = bundleID.lowercased()
    return neverListed.contains { $0.lowercased() == lowered } ? .neverListed : nil
  }

  static func needsWarning(_ bundleID: String) -> Bool {
    warned.contains { $0.lowercased() == bundleID.lowercased() }
  }

  mutating func add(_ entry: Entry) throws(Refusal) {
    if let refusal = Self.refusal(for: entry.bundleID) { throw refusal }
    entries.removeAll { $0.bundleID.lowercased() == entry.bundleID.lowercased() }
    entries.append(entry)
  }

  mutating func remove(bundleID: String) {
    entries.removeAll { $0.bundleID.lowercased() == bundleID.lowercased() }
  }

  /// Entries that became never-listed after they were added (a newer AMATE Desk) do not count.
  func entry(for bundleID: String) -> Entry? {
    guard Self.refusal(for: bundleID) == nil else { return nil }
    return entries.first { $0.bundleID.lowercased() == bundleID.lowercased() }
  }
}

/// Where AMATE Desk keeps what the person set: the list and whether it is paused. A file that cannot
/// be read counts as paused with an empty list, so a damaged file never lets a step through.
struct DeskSettings: Codable, Equatable, Sendable {
  var apps = AppList()
  /// Set when the person stops a step; only AMATE Desk's window clears it.
  var paused = false

  static var defaultURL: URL {
    URL.applicationSupportDirectory.appending(path: "AMATE Desk/settings.json")
  }

  static func load(from url: URL = defaultURL) -> DeskSettings {
    guard FileManager.default.fileExists(atPath: url.path) else { return DeskSettings() }
    guard let data = try? Data(contentsOf: url), let settings = try? JSONDecoder().decode(Self.self, from: data)
    else { return DeskSettings(paused: true) }
    return settings
  }

  func save(to url: URL = defaultURL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try JSONEncoder().encode(self).write(to: url, options: .atomic)
  }

  /// Reads, changes and writes the file under an exclusive lock on a file beside it. The agent and a
  /// copy of AMATE Desk opened from Finder both write the settings, so a change made between another
  /// writer's read and write is never lost. A file whose contents cannot be decoded is kept beside it as
  /// `.damaged`, and the change starts from an empty, paused list rather than from what it held. A file
  /// that cannot be read at all (its permissions, say) is left where it is and the change fails, so the
  /// window says the change was not saved instead of quietly starting the list again.
  static func update(at url: URL = defaultURL, _ change: (inout DeskSettings) -> Void) throws -> DeskSettings {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let lock = open(url.path + ".lock", O_RDWR | O_CREAT | O_CLOEXEC, 0o600)
    guard lock >= 0 else { throw CocoaError(.fileWriteNoPermission) }
    // Closing the descriptor lets go of the lock.
    defer { close(lock) }
    guard flock(lock, LOCK_EX) == 0 else { throw CocoaError(.fileLocking) }
    var settings = DeskSettings()
    if FileManager.default.fileExists(atPath: url.path) {
      let data = try Data(contentsOf: url)
      if let read = try? JSONDecoder().decode(Self.self, from: data) {
        settings = read
      } else {
        let damaged = url.appendingPathExtension("damaged")
        try? FileManager.default.removeItem(at: damaged)
        try FileManager.default.moveItem(at: url, to: damaged)
        settings.paused = true
      }
    }
    change(&settings)
    try settings.save(to: url)
    return settings
  }
}
