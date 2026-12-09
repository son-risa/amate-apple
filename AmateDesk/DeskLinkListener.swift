import Foundation

/// Answers AMATE on the agent's Mach service. A connection whose code signature does not meet
/// `DeskLink.amateRequirement` is cut before any message is delivered.
final class DeskLinkListener: NSObject, NSXPCListenerDelegate, @unchecked Sendable {
  private let listener: NSXPCListener
  private let requirement: String
  private let runner: DeskRunner
  private let status: @Sendable () async -> DeskStatus

  /// Nil without a team: an unsigned build cannot name the service or check its peer.
  init?(team: String, runner: DeskRunner, status: @escaping @Sendable () async -> DeskStatus) {
    guard !team.isEmpty else { return nil }
    listener = NSXPCListener(machServiceName: DeskLink.serviceName(team: team))
    requirement = DeskLink.amateRequirement(team: team)
    self.runner = runner
    self.status = status
    super.init()
  }

  func start() {
    listener.delegate = self
    listener.resume()
  }

  func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
    connection.setCodeSigningRequirement(requirement)
    connection.exportedInterface = NSXPCInterface(with: DeskLinkService.self)
    let export = DeskLinkExport(runner: runner, status: status)
    connection.exportedObject = export
    // AMATE makes a connection per message and closes it after the reply; one that closes first means
    // AMATE quit or gave up, so the step it sent is stopped.
    connection.invalidationHandler = { [runner, sender = export.sender] in
      Task { await runner.senderGone(sender) }
    }
    connection.resume()
    return true
  }
}

final class DeskLinkExport: NSObject, DeskLinkService, @unchecked Sendable {
  private let runner: DeskRunner
  private let currentStatus: @Sendable () async -> DeskStatus
  let sender = UUID()

  init(runner: DeskRunner, status: @escaping @Sendable () async -> DeskStatus) {
    self.runner = runner
    currentStatus = status
  }

  func run(_ request: Data, reply: @escaping @Sendable (Data) -> Void) {
    Task {
      let result: DeskRunResult
      if let request = try? JSONDecoder().decode(DeskReadRequest.self, from: request) {
        result = await runner.run(request, sender: sender)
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
      var status = await currentStatus()
      let held = await runner.paused
      status.paused = status.paused || held
      status.pauseNotSaved = await runner.pauseNotSaved
      reply((try? JSONEncoder().encode(status)) ?? Data())
    }
  }
}
