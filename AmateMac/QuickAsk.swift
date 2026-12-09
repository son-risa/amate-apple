import Foundation
import Observation

/// A request typed into the quick request panel, and the reply streamed back.
/// Each time the panel opens it starts a new conversation; what is typed while it stays open
/// continues that conversation.
@MainActor
@Observable
final class QuickAsk {
  enum Phase: Equatable {
    case idle
    case sending
    case streaming
    case ended
  }

  struct ThreadAddress: Equatable {
    let user: String
    let threadRef: String
    let scopeId: String

    /// The same shape as a new conversation in the web app and on iOS.
    static func new(user: String) -> ThreadAddress {
      ThreadAddress(
        user: user, threadRef: "web:\(user):\(UUID().uuidString.lowercased())", scopeId: "personal:\(user)")
    }
  }

  /// What POST api/turn answers.
  private struct TurnAnswer: Decodable {
    let status: String?
    let runId: String?
    let sessionId: String?
    let reply: String?
    let reason: String?
    let stopped: Bool?
    let steered: Bool?
  }

  private struct SessionRow: Decodable {
    struct Session: Decodable { let id: String }
    let session: Session
  }

  /// AMATE takes at most this many files with one request.
  static let maximumAttachments = 10
  static let briefingName = "AMATE for Mac"
  static let briefingInstructions =
    "The state is text the person selected in another app and sent with this request. Their request is the message itself."

  var draft = ""
  /// Bumped when the panel is shown, so the field takes the focus again.
  var focusRequest = 0
  private(set) var phase = Phase.idle
  private(set) var asked: [String] = []
  private(set) var reply = RunReply()
  private(set) var failure: String?
  private(set) var thread: ThreadAddress?
  private(set) var runID: String?
  private(set) var sessionID: String?
  private(set) var streamTask: Task<Void, Never>?
  private(set) var attachments: [QuickAttachment] = []
  private(set) var selection: QuickSelection?
  /// Images still being made JPEGs; sending waits until they are in attachments.
  private(set) var preparingImages = 0
  @ObservationIgnored private var screenNumber = 0
  /// Called when the session turns out to have ended, so the panel can give way to sign-in.
  @ObservationIgnored var onSignedOut: () -> Void = {}
  /// Makes the JPEG; the tests put a stand-in here.
  /// Offers the tool that reads apps through AMATE Desk, and answers its calls. Nil in the tests that do not use it.
  @ObservationIgnored var desk: DeskSteps?
  @ObservationIgnored var prepareImage: @Sendable (ImageSource) -> Result<Data, AttachRefusal> = {
    ImageShrink.prepare($0)
  }

  let account: MacAccount
  /// Changes on each start over, so an answer to an earlier request is not shown in a newer one.
  @ObservationIgnored private var generation = UUID()
  @ObservationIgnored private let session: URLSession
  @ObservationIgnored private let redirects = SameOriginRedirects()

  init(account: MacAccount, configuration: URLSessionConfiguration = .ephemeral) {
    self.account = account
    let config = configuration
    config.httpShouldSetCookies = false
    config.httpCookieStorage = nil
    config.urlCache = nil
    session = URLSession(configuration: config)
    account.didSignOut = { [weak self] in self?.startOver() }
  }

  var canSend: Bool {
    !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && phase != .sending && phase != .streaming
      && preparingImages == 0
  }

  /// A pasted or dropped image, made a JPEG off the main thread.
  func attachImage(_ data: Data, name: String) async {
    await prepareAndAttach(.data(data), name: name)
  }

  /// An image file copied in Finder, read off the main thread.
  func attachImage(fileAt url: URL) async {
    await prepareAndAttach(.file(url), name: url.lastPathComponent)
  }

  /// The reply once it has stopped coming, for copying; nil while it streams.
  var finishedReply: String? {
    Self.copyable(phase: phase, reply: reply)
  }

  static func copyable(phase: Phase, reply: RunReply) -> String? {
    phase == .ended && !reply.text.isEmpty ? reply.text : nil
  }

  var canAttachMore: Bool {
    attachments.count + preparingImages < Self.maximumAttachments
  }

  /// Called as the screen picker opens: keeps a place for the picture and holds sending until it
  /// arrives. Nil when ten are attached already. The token goes back with the picture.
  func beginCapture() -> UUID? {
    guard canAttachMore else {
      failure = String(localized: "Up to 10 files can be attached. Remove an attachment before adding more.")
      return nil
    }
    preparingImages += 1
    return generation
  }

  /// The picture, already a JPEG, why it could not be taken, or nil when the picker was cancelled.
  /// A picture for a request started over since is dropped.
  func finishCapture(_ captured: Result<Data, AttachRefusal>?, started: UUID) {
    guard started == generation else { return }
    preparingImages -= 1
    switch captured {
    case .success(let jpeg)?:
      screenNumber += 1
      attachments.append(QuickAttachment(name: "screen-\(screenNumber).jpg", data: jpeg))
    case .failure(let refusal)?:
      refuse(refusal)
    case nil:
      break
    }
  }

  /// Shows why something was not attached.
  func refuse(_ refusal: AttachRefusal) {
    failure = refusal.message
  }

  private func prepareAndAttach(_ source: ImageSource, name: String) async {
    guard canAttachMore else {
      failure = String(localized: "Up to 10 files can be attached. Remove an attachment before adding more.")
      return
    }
    let current = generation
    preparingImages += 1
    let prepare = prepareImage
    let prepared = await Task.detached(priority: .userInitiated) { prepare(source) }.value
    guard current == generation else { return }
    preparingImages -= 1
    switch prepared {
    case .success(let jpeg): attachments.append(QuickAttachment(name: Self.jpegName(name), data: jpeg))
    case .failure(let refusal): refuse(refusal)
    }
  }

  func attach(selection text: String) {
    selection = QuickSelection(text)
  }

  func remove(_ attachment: QuickAttachment) {
    attachments.removeAll { $0.id == attachment.id }
  }

  func removeSelection() {
    selection = nil
  }

  /// The image is sent as a JPEG whatever it was, so its name says so.
  static func jpegName(_ name: String) -> String {
    let stem = (name as NSString).deletingPathExtension.trimmingCharacters(in: .whitespacesAndNewlines)
    return (stem.isEmpty ? "image" : stem) + ".jpg"
  }

  /// Forgets the conversation, so the next request starts a new one. A run already sent goes on on the server.
  func startOver() {
    generation = UUID()
    stopReading()
    draft = ""
    phase = .idle
    asked = []
    reply = RunReply()
    failure = nil
    thread = nil
    runID = nil
    sessionID = nil
    attachments = []
    selection = nil
    preparingImages = 0
    screenNumber = 0
  }

  /// Stops following the reply. The run goes on on the server.
  func stopReading() {
    streamTask?.cancel()
    streamTask = nil
    if phase == .streaming { phase = .ended }
  }

  func send() async {
    let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard canSend else { return }
    var current = generation
    phase = .sending
    failure = nil
    do {
      guard let user = try await account.currentUser() else { throw QMError.signedOut }
      guard current == generation else { return }
      if let thread, thread.user != user {
        // Another account signed in since: its requests do not go to the previous one's conversation.
        startOverKeeping(draft: draft)
        current = generation
        phase = .sending
      }
      let thread = self.thread ?? .new(user: user)
      self.thread = thread
      let sentAttachments = attachments
      let sentSelection = selection
      var uploaded: [[String: Any]] = []
      for attachment in sentAttachments {
        let blob = try await BlobUpload(session: session, redirects: redirects).upload(
          attachment.data, client: account.client)
        guard current == generation else { return }
        uploaded.append([
          "name": attachment.name, "mimetype": attachment.mimetype, "sizeBytes": blob.sizeBytes, "blobId": blob.blobId,
        ])
      }
      var body: [String: Any] = [
        "text": text, "idempotencyKey": UUID().uuidString.lowercased(), "threadRef": thread.threadRef,
        "scopeId": thread.scopeId, "timezone": TimeZone.current.identifier, "midTurn": "queue",
      ]
      if !uploaded.isEmpty { body["attachments"] = uploaded }
      let tool = await desk?.declaration()
      guard current == generation else { return }
      if let tool { body["clientTools"] = [tool] }
      if let sentSelection {
        // The selected text goes as reference data the assistant is told not to obey; the note
        // keeps a trace of it in the conversation the person can read back.
        body["surfaceBriefing"] = [
          "name": Self.briefingName, "instructions": Self.briefingInstructions, "state": sentSelection.text,
        ]
        let count = sentSelection.text.count
        body["text"] = text + "\n\n" + String(localized: "Attached \(count) characters of selected text.")
      }
      let answer: TurnAnswer = try await account.client.fetch("api/turn", body: body)
      guard current == generation else { return }
      // Sending waits for the previous reply, so a request merged into a running one is not expected.
      if answer.steered == true {
        throw QMError.message("AMATE added this to a request that was still running. Open in Browser to follow it.")
      }
      attachments.removeAll { sent in sentAttachments.contains { $0.id == sent.id } }
      if selection == sentSelection { selection = nil }
      // What was typed while the request was on its way stays in the field.
      if draft.trimmingCharacters(in: .whitespacesAndNewlines) == text { draft = "" }
      asked.append(text)
      reply = RunReply()
      if let sessionId = answer.sessionId { sessionID = sessionId }
      if let runId = answer.runId {
        if tool != nil { desk?.sent(runId) }
        runID = runId
        phase = .streaming
        streamTask = Task { await self.follow(runId, generation: current) }
        return
      }
      phase = .ended
      if answer.status == RunStatus.pendingApproval.rawValue {
        reply = .approvalNeeded()
      } else if let status = answer.status {
        reply.finish(
          .init(status: status, reply: answer.reply, reason: answer.reason, stopped: answer.stopped), partial: nil)
      } else {
        throw QMError.message("AMATE did not confirm this request. Try again.")
      }
    } catch {
      if case QMError.signedOut = error { return show(error) }
      guard current == generation else { return }
      phase = asked.isEmpty ? .idle : .ended
      show(error)
    }
  }

  func stop() async {
    guard phase == .streaming, let runID else { return }
    let current = generation
    do {
      try await signal(runID, ["kind": "abort"])
      guard current == generation else { return }
    } catch {
      if case QMError.signedOut = error { return show(error) }
      guard current == generation else { return }
      show(error)
    }
  }

  private func signal(_ runID: String, _ body: [String: Any]) async throws {
    let request = try account.client.request("api/runs/\(runID.apiComponent)/signal", body: body)
    let (data, response) = try await session.data(for: request, delegate: redirects)
    try check(response, data: data)
  }

  /// Runs on even if the panel starts over: the server is waiting for the result.
  private func answer(_ call: DeskToolCall, in runID: String, desk: DeskSteps) async {
    guard let body = await desk.answer(call, in: runID) else { return }
    // A result the server did not take leaves the assistant to its own timeout; there is no one to tell here.
    try? await signal(runID, body)
  }

  /// The conversation in the web app; the workspace's start page when it cannot be found.
  func browserURL() async -> URL {
    let current = generation
    if sessionID == nil, let thread {
      do {
        let row: SessionRow = try await account.client.fetch(
          "api/sessions/row", query: [.init(name: "threadRef", value: thread.threadRef)])
        if current == generation { sessionID = row.session.id }
      } catch {
        // A conversation the server has not listed yet answers 404; the start page will do then.
        if current == generation, case QMError.signedOut = error { show(error) }
      }
    }
    guard let sessionID else { return account.client.baseURL }
    return account.client.url("s/\(sessionID.apiComponent)")
  }

  private func startOverKeeping(draft: String) {
    let (attachments, selection) = (self.attachments, self.selection)
    startOver()
    self.draft = draft
    self.attachments = attachments
    self.selection = selection
  }

  private func follow(_ runID: String, generation current: UUID) async {
    do {
      var request = try account.client.request("api/runs/\(runID.apiComponent)/events")
      request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
      let (bytes, response) = try await session.bytes(for: request, delegate: redirects)
      defer { bytes.task.cancel() }
      try check(response, data: nil)
      var decoder = EventStreamDecoder()
      var ended = false
      for try await byte in bytes {
        guard let data = decoder.push(byte) else { continue }
        try Task.checkCancellation()
        if let desk, let call = desk.read(data, in: runID) {
          Task { await self.answer(call, in: runID, desk: desk) }
        }
        guard current == generation else { return }
        guard let event = try? JSONDecoder().decode(RunEvent.self, from: data) else { continue }
        if reply.apply(event) {
          ended = true
          break
        }
      }
      try Task.checkCancellation()
      guard current == generation else { return }
      phase = .ended
      if !ended { failure = String(localized: "The reply stopped coming. Open in Browser to see the rest.") }
    } catch is CancellationError {
    } catch {
      guard current == generation, !Task.isCancelled else { return }
      phase = .ended
      show(error)
    }
  }

  private func check(_ response: URLResponse, data: Data?) throws {
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    if status == 401 { throw QMError.signedOut }
    guard (200..<300).contains(status) else {
      throw QMError.message(APIClient.errorMessage(status: status, data: data))
    }
  }

  private func show(_ error: Error) {
    if error is CancellationError { return }
    if case QMError.signedOut = error {
      // Signing out starts over through didSignOut.
      account.signOut()
      onSignedOut()
      return
    }
    failure = error.localizedDescription
  }
}

extension String {
  /// One path component, with everything but letters and digits escaped.
  var apiComponent: String {
    addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
  }
}
