import Foundation

/// Answers AMATE on the agent's Mach service. A connection whose code signature does not meet
/// `DeskLink.amateRequirement` is cut before any message is delivered.
final class DeskLinkListener: NSObject, NSXPCListenerDelegate, @unchecked Sendable {
  private let listener: NSXPCListener
  private let requirement: String
  private let export: DeskLinkExport

  /// Nil without a team: an unsigned build cannot name the service or check its peer.
  init?(team: String, runner: DeskRunner, status: @escaping @Sendable () async -> DeskStatus) {
    guard !team.isEmpty else { return nil }
    listener = NSXPCListener(machServiceName: DeskLink.serviceName(team: team))
    requirement = DeskLink.amateRequirement(team: team)
    export = DeskLinkExport(runner: runner, status: status)
    super.init()
  }

  func start() {
    listener.delegate = self
    listener.resume()
  }

  func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
    connection.setCodeSigningRequirement(requirement)
    connection.exportedInterface = NSXPCInterface(with: DeskLinkService.self)
    connection.exportedObject = export
    connection.resume()
    return true
  }
}

final class DeskLinkExport: NSObject, DeskLinkService, @unchecked Sendable {
  private let runner: DeskRunner
  private let currentStatus: @Sendable () async -> DeskStatus

  init(runner: DeskRunner, status: @escaping @Sendable () async -> DeskStatus) {
    self.runner = runner
    currentStatus = status
  }

  func run(_ request: Data, reply: @escaping @Sendable (Data) -> Void) {
    Task {
      let result: DeskRunResult
      if let request = try? JSONDecoder().decode(DeskReadRequest.self, from: request) {
        result = await runner.run(request)
      } else {
        result = .refused("The step is not one AMATE Desk knows.")
      }
      reply((try? JSONEncoder().encode(result)) ?? Data())
    }
  }

  func stop(reply: @escaping @Sendable () -> Void) {
    Task {
      await runner.stop()
      reply()
    }
  }

  func status(reply: @escaping @Sendable (Data) -> Void) {
    Task {
      let status = await currentStatus()
      reply((try? JSONEncoder().encode(status)) ?? Data())
    }
  }
}
