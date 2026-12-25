import AppKit
import Observation

/// Asks AMATE Desk how it stands, over the Mach service its agent vends. AMATE Desk's code signature
/// is checked before its reply is read. AMATE only shows the answer; it has no way to change AMATE Desk.
@MainActor
@Observable
final class DeskLinkClient {
  enum State: Equatable {
    case unchecked
    /// No answer, and LaunchServices knows no app with AMATE Desk's bundle ID.
    case notInstalled
    /// Installed but no answer: not allowed to run in the background, not started since it was
    /// installed, or not signed as AMATE Desk.
    case unreachable
    case needsSetup(DeskStatus)
    case ready(DeskStatus)
  }

  private(set) var state: State = .unchecked
  /// While a check waits for AMATE Desk, which may take up to its timeout.
  var isChecking: Bool { running > 0 }
  private var running = 0
  private var started = 0
  /// The check whose answer is shown.
  private var shown = 0
  private(set) var lastChecked: Date?
  private let fetch: @Sendable () async -> DeskStatus?
  private let isInstalled: @MainActor () -> Bool
  private let sendStop: @Sendable () async -> Bool

  init(
    fetch: @escaping @Sendable () async -> DeskStatus? = { await DeskLinkClient.fetchStatus(team: DeskLink.team) },
    isInstalled: @escaping @MainActor () -> Bool = { DeskLinkClient.deskIsInstalled() },
    sendStop: @escaping @Sendable () async -> Bool = { await DeskLinkClient.stop(team: DeskLink.team) }
  ) {
    self.fetch = fetch
    self.isInstalled = isInstalled
    self.sendStop = sendStop
  }

  /// The menu offers Stop AMATE Desk Reading only while AMATE Desk is ready.
  var offersStop: Bool {
    if case .ready = state { return true }
    return false
  }

  /// The menu's Stop AMATE Desk Reading: asks AMATE Desk to stop, then checks again so the menu shows
  /// how AMATE Desk stands after it. AMATE Desk stays paused until the person resumes it there.
  func stopReading() async {
    _ = await sendStop()
    await refresh()
  }

  /// Checks may overlap (the menu's button and a request's declaration). Each shows its answer unless
  /// a check that began later has already shown its own.
  func refresh() async {
    started += 1
    let check = started
    running += 1
    let status = await fetch()
    running -= 1
    guard check > shown else { return }
    shown = check
    state = status == nil && !isInstalled() ? .notInstalled : Self.state(for: status)
    lastChecked = Date()
  }

  /// Asks LaunchServices, which answers inside the app sandbox, for an app with AMATE Desk's bundle ID.
  /// It finds one in any folder Finder has seen, not only in Applications.
  static func deskIsInstalled() -> Bool {
    NSWorkspace.shared.urlForApplication(withBundleIdentifier: DeskLink.deskBundleIdentifier) != nil
  }

  nonisolated static func state(for status: DeskStatus?) -> State {
    guard let status else { return .unreachable }
    return status.isReady ? .ready(status) : .needsSetup(status)
  }

  /// Nil when AMATE Desk does not answer within `timeout` seconds.
  nonisolated static func fetchStatus(team: String, timeout: TimeInterval = 5) async -> DeskStatus? {
    await ask(team: team, timeout: timeout) { proxy, answer in
      proxy.status { answer(try? JSONDecoder().decode(DeskStatus.self, from: $0)) }
    }
  }

  /// Nil when AMATE Desk cannot be reached or does not answer within `timeout` seconds. AMATE Desk
  /// stops a step whose connection closes, so giving up here also ends the step.
  nonisolated static func run(_ request: DeskReadRequest, team: String, timeout: TimeInterval) async -> DeskRunResult? {
    guard let data = try? JSONEncoder().encode(request) else { return nil }
    return await ask(team: team, timeout: timeout) { proxy, answer in
      proxy.run(data) { answer(try? JSONDecoder().decode(DeskRunResult.self, from: $0)) }
    }
  }

  /// The menu's stop. False when AMATE Desk did not confirm it.
  nonisolated static func stop(team: String, timeout: TimeInterval = 5) async -> Bool {
    await ask(team: team, timeout: timeout) { proxy, answer in
      proxy.stop { answer(true) }
    } ?? false
  }

  /// One message on a connection of its own, closed once the reply, an error or the timeout comes.
  private nonisolated static func ask<Value: Sendable>(
    team: String, timeout: TimeInterval,
    _ send: @escaping @Sendable (DeskLinkService, @escaping @Sendable (Value?) -> Void) -> Void
  ) async -> Value? {
    guard !team.isEmpty else { return nil }
    let connection = NSXPCConnection(machServiceName: DeskLink.serviceName(team: team), options: [])
    connection.remoteObjectInterface = NSXPCInterface(with: DeskLinkService.self)
    connection.setCodeSigningRequirement(DeskLink.deskRequirement(team: team))
    connection.resume()
    defer { connection.invalidate() }
    return await withCheckedContinuation { continuation in
      let once = ResumeOnce<Value>(continuation)
      DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { once.resume(nil) }
      let proxy = connection.remoteObjectProxyWithErrorHandler { _ in once.resume(nil) } as? DeskLinkService
      guard let proxy else {
        once.resume(nil)
        return
      }
      send(proxy) { once.resume($0) }
    }
  }
}

/// The reply, the error handler and the timeout race; only the first one counts.
private final class ResumeOnce<Value: Sendable>: @unchecked Sendable {
  private let lock = NSLock()
  private var continuation: CheckedContinuation<Value?, Never>?

  init(_ continuation: CheckedContinuation<Value?, Never>) {
    self.continuation = continuation
  }

  func resume(_ value: Value?) {
    lock.lock()
    let continuation = self.continuation
    self.continuation = nil
    lock.unlock()
    continuation?.resume(returning: value)
  }
}
