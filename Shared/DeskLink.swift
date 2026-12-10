import Foundation

/// How AMATE and AMATE Desk talk on the same Mac. AMATE Desk is a launchd agent that vends a Mach
/// service; its name starts with the App Group both apps carry, which is how the sandboxed AMATE may
/// look it up. Each side checks the other's code signature before a message goes through.
enum DeskLink {
  /// Raised when a message changes shape. AMATE treats an AMATE Desk with another version as not ready;
  /// AMATE Desk does not learn AMATE's version over the status call.
  static let version = 2
  static let agentLabel = "jp.co.sonrisa.amate.desk"
  static let deskBundleIdentifier = "jp.co.sonrisa.amate.desk"
  static let amateBundleIdentifier = "jp.co.sonrisa.amate"

  /// The team, set from `DEVELOPMENT_TEAM` when the app is built. Empty in CI's unsigned builds.
  static var team: String {
    (Bundle.main.object(forInfoDictionaryKey: "AmateTeamIdentifier") as? String) ?? ""
  }

  static func appGroup(team: String) -> String { "\(team).jp.co.sonrisa.amate" }
  static func serviceName(team: String) -> String { "\(appGroup(team: team)).desk" }

  /// The Mac App Store's leaf certificate. Apple's, so it does not name the team.
  static let appStoreCertificateField = "1.2.840.113635.100.6.1.9"
  /// TestFlight's leaf certificate ("TestFlight Beta Distribution"). Also Apple's, without the team.
  static let testFlightCertificateField = "1.2.840.113635.100.6.1.25.1"

  /// AMATE as the App Store or TestFlight signs it, or as the team signs it for development.
  /// Apple's certificates do not name the team, so those branches check the team-identifier
  /// entitlement, which the App Store and TestFlight keep in the signature.
  static func amateRequirement(team: String) -> String {
    #"identifier "\#(amateBundleIdentifier)" and anchor apple generic and ((("#
      + #"certificate leaf[field.\#(appStoreCertificateField)] or "#
      + #"certificate leaf[field.\#(testFlightCertificateField)]) and "#
      + #"entitlement["com.apple.developer.team-identifier"] = "\#(team)") or "#
      + #"certificate leaf[subject.OU] = "\#(team)")"#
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
  /// Takes a JSON `DeskReadRequest` and replies with a `DeskRunResult`. One at a time.
  func run(_ request: Data, reply: @escaping @Sendable (Data) -> Void)
  /// Stops what is running and pauses AMATE Desk until the person resumes it in AMATE Desk.
  func stop(reply: @escaping @Sendable () -> Void)
}

/// One step that only reads, as AMATE passes it on from the assistant. AMATE Desk checks it against
/// the apps the person listed and builds desk's command from these fields alone.
struct DeskReadRequest: Codable, Equatable, Sendable {
  enum Step: String, Codable, Sendable {
    /// Reads the front window's elements, with a picture of it when `screenshot` is true.
    case look
    /// Scrolls the window, or the element `element`, then looks again.
    case scroll
    /// Selects the element `element` (a row, a cell, a tab or a disclosure triangle), then looks again.
    case choose
  }

  enum Direction: String, Codable, Sendable {
    case up, down, left, right
  }

  /// A bundle ID from the list.
  var app: String
  var step: Step
  var element: Int?
  var direction: Direction?
  var screenshot: Bool?
  /// AMATE Desk stops and answers by then, before AMATE's own wait for the result runs out.
  var deadline: Date
}

/// What a step came to.
struct DeskRunResult: Codable, Equatable, Sendable {
  enum Outcome: String, Codable, Sendable {
    case done
    /// Not run: the reason is in `message`.
    case refused
    case failed
    case stopped
    case timedOut
  }

  var outcome: Outcome
  var message: String
  /// The app's name as desk saw it, for the record.
  var appName: String?
  var tree: String?
  var screenshotPNG: Data?

  static func refused(_ message: String) -> DeskRunResult { .init(outcome: .refused, message: message) }
}

/// What AMATE Desk reports about itself. AMATE only shows it; nothing here can be changed from AMATE.
struct DeskStatus: Codable, Equatable, Sendable {
  var linkVersion: Int
  var appVersion: String
  /// nil when desk could not be asked.
  var permissions: DeskPermissions?
  var runsInBackground: Bool
  /// Paused after the person stopped a step, until they resume it in AMATE Desk.
  var paused = false
  /// AMATE Desk could not write the pause to its settings; it holds until AMATE Desk quits.
  var pauseNotSaved = false
  /// The apps the person let AMATE read.
  var listedApps: [ListedApp] = []

  struct ListedApp: Codable, Equatable, Sendable {
    var name: String
    var bundleID: String
  }

  var isReady: Bool {
    guard let permissions else { return false }
    return linkVersion == DeskLink.version && runsInBackground && permissions.allGranted
  }
}

extension DeskStatus {
  private enum CodingKeys: String, CodingKey {
    case linkVersion, appVersion, permissions, runsInBackground, paused, pauseNotSaved, listedApps
  }

  /// Fields added after the first link version may be missing from an older AMATE Desk; AMATE then still
  /// reads its version and shows it as not ready, rather than failing to read the status at all.
  init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    linkVersion = try container.decode(Int.self, forKey: .linkVersion)
    appVersion = try container.decode(String.self, forKey: .appVersion)
    permissions = try container.decodeIfPresent(DeskPermissions.self, forKey: .permissions)
    runsInBackground = try container.decode(Bool.self, forKey: .runsInBackground)
    paused = try container.decodeIfPresent(Bool.self, forKey: .paused) ?? false
    pauseNotSaved = try container.decodeIfPresent(Bool.self, forKey: .pauseNotSaved) ?? false
    listedApps = try container.decodeIfPresent([ListedApp].self, forKey: .listedApps) ?? []
  }
}

/// The permissions desk reports for the app that starts it (`desk permissions`). desk also reports
/// Input Monitoring, which AMATE Desk neither asks for nor needs, so it is not kept.
struct DeskPermissions: Codable, Equatable, Sendable {
  var accessibility: Bool
  var screenRecording: Bool

  var allGranted: Bool { accessibility && screenRecording }
}
