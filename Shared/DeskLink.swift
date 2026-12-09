import Foundation

/// How AMATE and AMATE Desk talk on the same Mac. AMATE Desk is a launchd agent that vends a Mach
/// service; its name starts with the App Group both apps carry, which is how the sandboxed AMATE may
/// look it up. Each side checks the other's code signature before a message goes through.
enum DeskLink {
  /// Raised when a message changes shape. AMATE treats an AMATE Desk with another version as not ready;
  /// AMATE Desk does not learn AMATE's version over the status call.
  static let version = 1
  static let agentLabel = "jp.co.sonrisa.amate.desk"
  static let deskBundleIdentifier = "jp.co.sonrisa.amate.desk"
  static let amateBundleIdentifier = "jp.co.sonrisa.amate"

  /// The team, set from `DEVELOPMENT_TEAM` when the app is built. Empty in CI's unsigned builds.
  static var team: String {
    (Bundle.main.object(forInfoDictionaryKey: "AmateTeamIdentifier") as? String) ?? ""
  }

  static func appGroup(team: String) -> String { "\(team).jp.co.sonrisa.amate" }
  static func serviceName(team: String) -> String { "\(appGroup(team: team)).desk" }

  /// AMATE as TestFlight and the App Store sign it (Apple's Mac App Store certificate), or as the
  /// team signs it for development.
  static func amateRequirement(team: String) -> String {
    #"identifier "\#(amateBundleIdentifier)" and anchor apple generic and "#
      + #"(certificate leaf[field.1.2.840.113635.100.6.1.9] or certificate leaf[subject.OU] = "\#(team)")"#
  }

  /// AMATE Desk as the team signs it: Developer ID for release, a development certificate otherwise.
  static func deskRequirement(team: String) -> String {
    #"identifier "\#(deskBundleIdentifier)" and anchor apple generic and certificate leaf[subject.OU] = "\#(team)""#
  }
}

/// The messages AMATE sends. Replies are JSON so their shape can change without touching this protocol.
@objc protocol DeskLinkService {
  /// Replies with a `DeskStatus`.
  func status(reply: @escaping @Sendable (Data) -> Void)
}

/// What AMATE Desk reports about itself. AMATE only shows it; nothing here can be changed from AMATE.
struct DeskStatus: Codable, Equatable, Sendable {
  var linkVersion: Int
  var appVersion: String
  /// nil when desk could not be asked.
  var permissions: DeskPermissions?
  var runsInBackground: Bool

  var isReady: Bool {
    guard let permissions else { return false }
    return linkVersion == DeskLink.version && runsInBackground && permissions.allGranted
  }
}

/// The permissions desk reports for the app that starts it (`desk permissions`). desk also reports
/// Input Monitoring, which AMATE Desk neither asks for nor needs, so it is not kept.
struct DeskPermissions: Codable, Equatable, Sendable {
  var accessibility: Bool
  var screenRecording: Bool

  var allGranted: Bool { accessibility && screenRecording }
}
