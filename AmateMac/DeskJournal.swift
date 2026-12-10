import CryptoKit
import Foundation

/// AMATE for Mac's record of the steps it asked AMATE Desk to take, one JSON line each, kept in the
/// app's own container. A step's "before" line is on disk before AMATE Desk is asked, and its
/// "after" line before the result goes back to the server. Each line carries the hash of the line
/// before it, so a line taken out or changed shows. Trees and pictures are never written; for an
/// element only its own line from the look before is kept.
///
/// The chain shows changes inside the file only. Lines cut from its end (at a line break) and the
/// whole file taken away leave a chain that still holds, so neither shows here; that needs a copy
/// kept elsewhere, which comes when lines are sent on.
final class DeskJournal {
  struct Entry: Codable, Equatable {
    enum Phase: String, Codable {
      case before, after
      /// Written at launch for a step that has a "before" and no "after": AMATE quit during it.
      case unknown
    }

    var seq: Int
    var time: Date
    var phase: Phase
    var runID: String
    var callID: String
    var app: String?
    var step: String?
    var element: Int?
    var elementLine: String?
    var direction: String?
    var outcome: String?
    /// The hash of the line before; empty for the first.
    var previous: String
    /// The computer name and the window id of the launch that wrote the line (`ThisMac`). Lines written
    /// before these were kept have neither.
    var mac: String?
    var window: String?
  }

  enum Failure: Error {
    case full
    case unwritable
    /// A line could not be read or does not carry the hash of the one before: the record was changed
    /// or cut, so no step runs until someone looks at it.
    case broken
  }

  /// Until lines can be sent on (a later change), steps stop when this many lines are kept. A step
  /// writes two (its "before" and "after"), so this is about 500 steps.
  static let lineLimit = 1_000

  static var defaultURL: URL {
    URL.applicationSupportDirectory.appending(path: "AMATE Desk Journal/steps.jsonl")
  }

  let url: URL
  private let mac: ThisMac
  private(set) var count = 0
  private var lastSeq = 0
  private var lastHash = ""

  /// Reads what is kept and closes steps left open by a previous launch.
  init(url: URL = DeskJournal.defaultURL, mac: ThisMac = .current) throws {
    self.url = url
    self.mac = mac
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    if !FileManager.default.fileExists(atPath: url.path) {
      guard FileManager.default.createFile(atPath: url.path, contents: nil) else { throw Failure.unwritable }
    }
    var open: [Entry] = []
    let data = try Data(contentsOf: url)
    // A line cut short by a write that did not finish.
    guard data.isEmpty || data.last == 0x0A else { throw Failure.broken }
    for line in data.split(separator: 0x0A, omittingEmptySubsequences: false).dropLast().map({ Data($0) }) {
      guard let entry = try? Self.decoder.decode(Entry.self, from: line), entry.previous == lastHash else {
        throw Failure.broken
      }
      count += 1
      lastHash = Self.hash(line)
      lastSeq = max(lastSeq, entry.seq)
      switch entry.phase {
      case .before: open.append(entry)
      case .after, .unknown: open.removeAll { $0.callID == entry.callID && $0.runID == entry.runID }
      }
    }
    for entry in open {
      try append(
        Entry(
          seq: 0, time: Date(), phase: .unknown, runID: entry.runID, callID: entry.callID, app: entry.app,
          outcome: "unknown", previous: ""))
    }
  }

  var isFull: Bool { count >= Self.lineLimit }

  /// Written and synced before AMATE Desk is asked.
  func before(_ request: DeskReadRequest, runID: String, callID: String, elementLine: String?) throws {
    guard !isFull else { throw Failure.full }
    try append(
      Entry(
        seq: 0, time: Date(), phase: .before, runID: runID, callID: callID, app: request.app,
        step: request.step.rawValue, element: request.element, elementLine: elementLine,
        direction: request.direction?.rawValue, previous: ""))
  }

  /// Written and synced before the running apps are read. list names no app.
  func beforeList(runID: String, callID: String) throws {
    guard !isFull else { throw Failure.full }
    try append(
      Entry(seq: 0, time: Date(), phase: .before, runID: runID, callID: callID, step: "list", previous: ""))
  }

  /// Written and synced before the result goes back. The app's name is the one desk saw.
  func after(_ result: DeskRunResult, runID: String, callID: String) throws {
    try append(
      Entry(
        seq: 0, time: Date(), phase: .after, runID: runID, callID: callID, app: result.appName,
        outcome: result.outcome.rawValue, previous: ""))
  }

  private func append(_ entry: Entry) throws {
    var entry = entry
    entry.seq = lastSeq + 1
    entry.previous = lastHash
    entry.mac = mac.name
    entry.window = mac.windowID
    let line = try Self.encoder.encode(entry)
    let handle = try FileHandle(forUpdating: url)
    defer { try? handle.close() }
    let end = try handle.seekToEnd()
    if end > 0 {
      // An earlier write that did not finish left no newline; a line added after it would join it.
      try handle.seek(toOffset: end - 1)
      guard try handle.read(upToCount: 1) == Data([0x0A]) else { throw Failure.broken }
    }
    try handle.write(contentsOf: line + Data([0x0A]))
    try handle.synchronize()
    lastSeq = entry.seq
    lastHash = Self.hash(line)
    count += 1
  }

  static func hash(_ line: Data) -> String {
    SHA256.hash(data: line).map { String(format: "%02x", $0) }.joined()
  }

  static func lines(at url: URL) throws -> [Data] {
    try Data(contentsOf: url).split(separator: 0x0A).map { Data($0) }
  }

  private static let encoder: JSONEncoder = {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    encoder.dateEncodingStrategy = .iso8601
    return encoder
  }()

  private static let decoder: JSONDecoder = {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return decoder
  }()
}
