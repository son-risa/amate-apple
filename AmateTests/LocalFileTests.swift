import XCTest

@testable import Amate

private func protection(_ url: URL) throws -> FileProtectionType? {
  try FileManager.default.attributesOfItem(atPath: url.path)[.protectionKey] as? FileProtectionType
}

private func excludedFromBackup(_ url: URL) throws -> Bool? {
  try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
}

/// Drafts are saved per account with complete file protection, in a folder left out of backups;
/// an unreadable draft is set aside rather than overwritten (RD-72).
final class DraftFileTests: XCTestCase {
  func testDraftsAreProtectedAndLeftOutOfBackups() throws {
    let account = "drafts-\(UUID().uuidString)"
    defer { DraftStore.removeAccount(account) }
    let store = DraftStore(account: account, thread: "thread")
    try store.write(.init(text: "kept"))
    XCTAssertEqual(try protection(store.file), .complete)
    XCTAssertEqual(try excludedFromBackup(store.file.deletingLastPathComponent()), true)
  }

  func testEachAccountHasItsOwnFolder() throws {
    let first = "drafts-\(UUID().uuidString)"
    let second = "drafts-\(UUID().uuidString)"
    defer {
      DraftStore.removeAccount(first)
      DraftStore.removeAccount(second)
    }
    let mine = DraftStore(account: first, thread: "thread")
    let theirs = DraftStore(account: second, thread: "thread")
    try mine.write(.init(text: "mine"))
    XCTAssertNotEqual(mine.file.deletingLastPathComponent(), theirs.file.deletingLastPathComponent())
    XCTAssertEqual(theirs.read().text, "")
  }

  /// Adapted from upstream/qm-ios/QMTests/DraftStoreTests.swift.
  func testUnreadableDraftIsSetAsideBeforeTheNextSave() throws {
    let account = "drafts-\(UUID().uuidString)"
    defer { DraftStore.removeAccount(account) }
    let store = DraftStore(account: account, thread: "thread")
    try store.write(.init(text: "kept"))
    let damaged = Data("{\"text\":".utf8)
    try damaged.write(to: store.file)

    XCTAssertEqual(store.read().text, "")
    try store.write(.init(text: "next"))

    let aside = try FileManager.default.contentsOfDirectory(
      at: store.file.deletingLastPathComponent(), includingPropertiesForKeys: nil
    ).filter { $0.lastPathComponent.hasPrefix(store.file.lastPathComponent + ".corrupt-") }
    XCTAssertEqual(aside.count, 1)
    XCTAssertEqual(try Data(contentsOf: aside[0]), damaged)
    XCTAssertEqual(store.read().text, "next")
  }
}

/// Attachments waiting to be sent are saved per account with complete file protection and left out
/// of backups; those no draft points to are removed when the signed-in account changes (RD-73).
final class SavedAttachmentTests: XCTestCase {
  private func prepared(_ text: String) throws -> PreparedAttachment {
    let source = FileManager.default.temporaryDirectory.appendingPathComponent(
      "attachment-\(UUID().uuidString).txt")
    try Data(text.utf8).write(to: source)
    defer { try? FileManager.default.removeItem(at: source) }
    return try AttachmentUpload.read(source)
  }

  func testSavedAttachmentsAreProtectedAndLeftOutOfBackups() throws {
    let account = "attachments-\(UUID().uuidString)"
    defer { try? AttachmentCache.removeAccount(account: account) }
    let attachment = try prepared("protected")
    try AttachmentCache.write(attachment, account: account, generation: AttachmentCache.generation)
    let folder = try AttachmentCache.directory(account: account)
    XCTAssertEqual(try protection(folder.appendingPathComponent(attachment.sha)), .complete)
    XCTAssertEqual(try excludedFromBackup(folder), true)
    XCTAssertNotEqual(folder, try AttachmentCache.directory(account: "other-\(account)"))
  }

  func testAttachmentsNoDraftPointsToAreRemoved() throws {
    let account = "attachments-\(UUID().uuidString)"
    defer { DraftStore.removeAccount(account) }
    let kept = try prepared("kept")
    let dropped = try prepared("dropped")
    for attachment in [kept, dropped] {
      try AttachmentCache.write(attachment, account: account, generation: AttachmentCache.generation)
    }
    var reference = UploadAttachment(
      name: "kept.txt", mimetype: "text/plain", sizeBytes: kept.size, blobId: "blob-kept")
    reference.localSHA = kept.sha
    try DraftStore(account: account, thread: "thread").write(
      .init(text: "with attachment", attachments: [reference]))

    try DraftStore.pruneAttachments(account)

    let folder = try AttachmentCache.directory(account: account)
    XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent(kept.sha).path))
    XCTAssertFalse(
      FileManager.default.fileExists(atPath: folder.appendingPathComponent(dropped.sha).path))
  }
}

@MainActor
private final class Transcriber: SpeechToTextProvider {
  var transcript = "spoken words"
  var files: [URL] = []

  func availability() async throws {}

  func transcribe(file: URL) async throws -> String {
    files.append(file)
    return transcript
  }
}

/// Dictation recordings and file preview copies are temporary files with complete file
/// protection, removed once transcribed or cancelled, and once the preview closes (RD-74).
@MainActor
final class TemporaryFileTests: XCTestCase {
  private func recordingModel(_ provider: Transcriber) -> NativeDictationModel {
    NativeDictationModel(
      provider: provider, microphonePermission: { true },
      startAudio: { url, _, _ in
        try Data("audio".utf8).write(to: url)
        return {}
      })
  }

  private func waitUntil(_ condition: () -> Bool) async {
    for _ in 0..<400 {
      if condition() { return }
      try? await Task.sleep(for: .milliseconds(5))
    }
  }

  private func recording(_ model: NativeDictationModel) -> URL? {
    Mirror(reflecting: model).children.first { $0.label == "_file" || $0.label == "file" }?.value
      as? URL
  }

  func testRecordingIsRemovedOnceTranscribed() async throws {
    let provider = Transcriber()
    let model = recordingModel(provider)
    model.start()
    await waitUntil { model.state == .recording }
    let file = try XCTUnwrap(recording(model))
    XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    model.finish()
    await waitUntil { model.completedText != nil }
    XCTAssertEqual(model.completedText, "spoken words")
    XCTAssertEqual(provider.files, [file])
    XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
  }

  func testRecordingIsRemovedWhenCancelled() async throws {
    let model = recordingModel(Transcriber())
    model.start()
    await waitUntil { model.state == .recording }
    let file = try XCTUnwrap(recording(model))
    XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    model.cancel()
    XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
  }

  func testPreviewCopyIsProtectedAndRemovedWhenReleased() throws {
    var preview: TemporaryPreviewFile? = try TemporaryPreviewFile(
      data: Data("preview".utf8), name: "report.txt")
    let url = try XCTUnwrap(preview?.url)
    XCTAssertEqual(try protection(url), .complete)
    preview = nil
    XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
  }

  func testMovedPreviewCopyIsProtected() throws {
    let source = FileManager.default.temporaryDirectory.appendingPathComponent(
      "download-\(UUID().uuidString)")
    try Data("downloaded".utf8).write(to: source)
    let preview = try TemporaryPreviewFile(moving: source, name: "report.txt")
    XCTAssertEqual(try protection(preview.url), .complete)
  }
}
