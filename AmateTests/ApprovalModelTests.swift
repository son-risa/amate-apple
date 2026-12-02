import AmateCore
import XCTest

@testable import Amate

/// Holds each request until the test answers it, so the test decides which load finishes first.
final class HeldTransport: HTTPTransport, @unchecked Sendable {
  private let lock = NSLock()
  private var held: [(URLRequest, CheckedContinuation<(Data, HTTPURLResponse), any Error>)] = []

  func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    try await withCheckedThrowingContinuation { continuation in
      lock.withLock { held.append((request, continuation)) }
    }
  }

  /// Waits until `count` requests have arrived in all.
  func arrived(_ count: Int) async {
    while lock.withLock({ held.count }) < count {
      try? await Task.sleep(for: .milliseconds(10))
    }
  }

  func path(_ index: Int) -> String? {
    lock.withLock { held[index].0.url?.path() }
  }

  func answer(_ index: Int, _ status: Int, _ body: String) {
    let (request, continuation) = lock.withLock { held[index] }
    let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
    continuation.resume(returning: (Data(body.utf8), response))
  }
}

@MainActor
final class ApprovalModelTests: XCTestCase {
  private let vault = TokenVault()
  private let discovery = """
    {"issuer":"https://id.example/oidc","authorization_endpoint":"https://id.example/oidc/authorize",
    "token_endpoint":"https://id.example/oidc/token",
    "custom_endpoints":{"ciba_pending":"https://id.example/oidc/ciba/pending"}}
    """
  private let r1 = #"[{"auth_req_id":"r1","client_id":"rp","scope":"openid","binding_message":"Pay 100","expires_in":200}]"#

  override func setUp() async throws {
    try vault.write(
      Tokens(
        accessToken: "at", refreshToken: "rt", expiresAt: .now.addingTimeInterval(3600),
        scope: ["openid", "ciba:approve"], key: DPoPKey()))
  }

  override func tearDown() async throws {
    vault.delete()
  }

  private func signedInModel(_ transport: HeldTransport) async -> ApprovalModel {
    let model = ApprovalModel(
      config: AppConfig(
        issuer: URL(string: "https://id.example/oidc")!, clientID: "c1",
        redirectURI: URL(string: "https://app.example/oauth/ios/callback")!),
      transport: transport)
    XCTAssertEqual(model.phase, .signedIn)
    // A first load, so discovery is cached and the next requests are only the lists.
    let first = Task { await model.loadApprovals() }
    await transport.arrived(1)
    transport.answer(0, 200, discovery)
    await transport.arrived(2)
    transport.answer(1, 200, "[]")
    await first.value
    return model
  }

  /// The poll or the reload on coming to the front starts a load while the tapped notice's load is
  /// under way; the list then keeps only the newer load, which must not make the request look gone.
  func testOpenFromNoticeIsDecidedByItsOwnLoad() async throws {
    let transport = HeldTransport()
    let model = await signedInModel(transport)
    let open = Task { await model.open(requestID: "r1") }
    await transport.arrived(3)
    let poll = Task { await model.loadApprovals() }
    await transport.arrived(4)
    XCTAssertEqual(transport.path(2), "/oidc/ciba/pending")
    XCTAssertEqual(transport.path(3), "/oidc/ciba/pending")
    transport.answer(2, 200, r1)
    await open.value
    XCTAssertEqual(model.path.map(\.item.id), ["r1"])
    XCTAssertNotNil(model.path.first?.deadline)
    XCTAssertNil(model.message)
    transport.answer(3, 200, r1)
    await poll.value
    XCTAssertEqual(model.approvals.map(\.id), ["r1"])
  }

  func testOpenSaysWhenTheRequestIsGone() async throws {
    let transport = HeldTransport()
    let model = await signedInModel(transport)
    let open = Task { await model.open(requestID: "r1") }
    await transport.arrived(3)
    transport.answer(2, 200, "[]")
    await open.value
    XCTAssertTrue(model.path.isEmpty)
    XCTAssertNotNil(model.message)
  }
}
