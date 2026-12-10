import Foundation
import Observation

/// Asks AMATE Desk how it stands, over the Mach service its agent vends. AMATE Desk's code signature
/// is checked before its reply is read. AMATE only shows the answer; it has no way to change AMATE Desk.
@MainActor
@Observable
final class DeskLinkClient {
  enum State: Equatable {
    case unchecked
    /// Not installed, not allowed to run in the background, or not signed as AMATE Desk.
    case unreachable
    case needsSetup(DeskStatus)
    case ready(DeskStatus)
  }

  private(set) var state: State = .unchecked
  private let fetch: @Sendable () async -> DeskStatus?

  init(fetch: @escaping @Sendable () async -> DeskStatus? = { await DeskLinkClient.fetchStatus(team: DeskLink.team) }) {
    self.fetch = fetch
  }

  func refresh() async {
    state = Self.state(for: await fetch())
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
