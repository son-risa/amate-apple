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
    let threadRef: String
    let scopeId: String

    /// The same shape as a new conversation in the web app and on iOS.
    static func new(user: String) -> ThreadAddress {
      ThreadAddress(threadRef: "web:\(user):\(UUID().uuidString.lowercased())", scopeId: "personal:\(user)")
    }
  }

  /// What POST api/turn answers.
  private struct TurnAnswer: Decodable {
    let status: String?
    let runId: String?
    let sessionId: String?
    let reply: String?
    let reason: String?
    let steered: Bool?
  }

  private struct SessionList: Decodable {
    struct Row: Decodable {
      let id: String
      let threadRef: String?
    }
    let sessions: [Row]
  }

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

  let account: MacAccount
  private let session: URLSession
  private let redirects = SameOriginRedirects()

  init(account: MacAccount, configuration: URLSessionConfiguration = .ephemeral) {
    self.account = account
    let config = configuration
    config.httpShouldSetCookies = false
    config.httpCookieStorage = nil
    config.urlCache = nil
    session = URLSession(configuration: config)
  }

  var canSend: Bool {
    !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && phase != .sending && phase != .streaming
  }

  /// Forgets the conversation, so the next request starts a new one. A run already sent goes on on the server.
  func startOver() {
    streamTask?.cancel()
    streamTask = nil
    draft = ""
    phase = .idle
    asked = []
    reply = RunReply()
    failure = nil
    thread = nil
    runID = nil
    sessionID = nil
  }

  func send() async {
    let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard canSend else { return }
    phase = .sending
    failure = nil
    guard let user = await account.currentUser() else {
      phase = asked.isEmpty ? .idle : .ended
      failure = String(localized: "Sign in to AMATE to ask.")
      return
    }
    let thread = self.thread ?? .new(user: user)
    self.thread = thread
    let body: [String: Any] = [
      "text": text, "idempotencyKey": UUID().uuidString.lowercased(), "threadRef": thread.threadRef,
      "scopeId": thread.scopeId, "timezone": TimeZone.current.identifier, "midTurn": "queue",
    ]
    do {
      let answer: TurnAnswer = try await account.client.fetch("api/turn", body: body)
      // Sending waits for the previous reply, so a request merged into a running one is not expected.
      if answer.steered == true {
        throw QMError.message("AMATE added this to a request that was still running. Open in Browser to follow it.")
      }
      draft = ""
      asked.append(text)
      reply = RunReply()
      if let sessionId = answer.sessionId { sessionID = sessionId }
      if let runId = answer.runId {
        runID = runId
        phase = .streaming
        streamTask = Task { await self.follow(runId) }
        return
      }
      phase = .ended
      if answer.status == RunStatus.pendingApproval.rawValue {
        reply = .approvalNeeded()
      } else if let status = answer.status {
        reply.finish(.init(status: status, reply: answer.reply, reason: answer.reason, stopped: nil), partial: nil)
      } else {
        throw QMError.message("AMATE did not confirm this request. Try again.")
      }
    } catch {
      phase = asked.isEmpty ? .idle : .ended
      show(error)
    }
  }

  func stop() async {
    guard phase == .streaming, let runID else { return }
    do {
      let request = try account.client.request("api/runs/\(runID)/signal", body: ["kind": "abort"])
      let (data, response) = try await session.data(for: request, delegate: redirects)
      try check(response, data: data)
    } catch {
      show(error)
    }
  }

  /// The conversation in the web app; the workspace's start page until the conversation is listed.
  func browserURL() async -> URL {
    if sessionID == nil, let thread,
      let list: SessionList = try? await account.client.fetch("api/sessions")
    {
      sessionID = list.sessions.first { $0.threadRef == thread.threadRef }?.id
    }
    guard let sessionID else { return account.client.baseURL }
    return account.client.url("s/\(sessionID)")
  }

  private func follow(_ runID: String) async {
    do {
      var request = try account.client.request("api/runs/\(runID)/events")
      request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
      let (bytes, response) = try await session.bytes(for: request, delegate: redirects)
      defer { bytes.task.cancel() }
      try check(response, data: nil)
      var decoder = EventStreamDecoder()
      var ended = false
      for try await byte in bytes {
        guard let data = decoder.push(byte) else { continue }
        try Task.checkCancellation()
        guard let event = try? JSONDecoder().decode(RunEvent.self, from: data) else { continue }
        if reply.apply(event) {
          ended = true
          break
        }
      }
      guard self.runID == runID else { return }
      phase = .ended
      if !ended { failure = String(localized: "The reply stopped coming. Open in Browser to see the rest.") }
    } catch is CancellationError {
    } catch {
      guard self.runID == runID else { return }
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
    if case QMError.signedOut = error { account.signOut() }
    failure = error.localizedDescription
  }
}
