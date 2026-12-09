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

  func refresh() async {
    state = Self.state(for: await Self.fetchStatus(team: DeskLink.team))
  }

  nonisolated static func state(for status: DeskStatus?) -> State {
    guard let status else { return .unreachable }
    return status.isReady ? .ready(status) : .needsSetup(status)
  }

  /// Nil when AMATE Desk does not answer within `timeout` seconds.
  nonisolated static func fetchStatus(team: String, timeout: TimeInterval = 5) async -> DeskStatus? {
    guard !team.isEmpty else { return nil }
    let connection = NSXPCConnection(machServiceName: DeskLink.serviceName(team: team), options: [])
    connection.remoteObjectInterface = NSXPCInterface(with: DeskLinkService.self)
    connection.setCodeSigningRequirement(DeskLink.deskRequirement(team: team))
    connection.resume()
    defer { connection.invalidate() }
    return await withCheckedContinuation { continuation in
      let once = ResumeOnce(continuation)
      DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { once.resume(nil) }
      let proxy = connection.remoteObjectProxyWithErrorHandler { _ in once.resume(nil) } as? DeskLinkService
      guard let proxy else {
        once.resume(nil)
        return
      }
      proxy.status { data in
        once.resume(try? JSONDecoder().decode(DeskStatus.self, from: data))
      }
    }
  }
}

/// The reply, the error handler and the timeout race; only the first one counts.
private final class ResumeOnce: @unchecked Sendable {
  private let lock = NSLock()
  private var continuation: CheckedContinuation<DeskStatus?, Never>?

  init(_ continuation: CheckedContinuation<DeskStatus?, Never>) {
    self.continuation = continuation
  }

  func resume(_ status: DeskStatus?) {
    lock.lock()
    let continuation = self.continuation
    self.continuation = nil
    lock.unlock()
    continuation?.resume(returning: status)
  }
}
