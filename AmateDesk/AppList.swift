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
    "com.apple.keychainaccess",
    "com.apple.Passwords",
    "com.1password.1password",
    "com.agilebits.onepassword7",
    "com.bitwarden.desktop",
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
}
