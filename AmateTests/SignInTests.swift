import CryptoKit
import XCTest
import os

@testable import Amate

/// Answers the code redemption with a session only when the verifier hashes to the code's challenge.
/// Adapted from upstream/qm-ios/QMTests/SignInTests.swift.
final class SignInProtocol: URLProtocol, @unchecked Sendable {
  /// How many times each host was asked to redeem a code.
  static let redemptions = OSAllocatedUnfairLock(initialState: [String: Int]())

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    Self.redemptions.withLock { $0[request.url?.host ?? "", default: 0] += 1 }
    let fields =
      URLComponents(
        string: "https://example.test/?" + String(decoding: request.bodyData, as: UTF8.self))?
      .queryItems ?? []
    let code = fields.first { $0.name == "code" }?.value ?? ""
    let verifier = fields.first { $0.name == "verifier" }?.value ?? ""
    let state = fields.first { $0.name == "state" }?.value ?? ""
    let challenge = Data(SHA256.hash(data: Data(verifier.utf8))).base64URL
    let valid =
      code == challenge + ":" + state && verifier.count == 43
      && request.url?.path == "/auth/desktop/redeem" && request.httpMethod == "POST"
    let response = HTTPURLResponse(
      url: request.url!, statusCode: valid ? 200 : 400, httpVersion: nil,
      headerFields: ["Set-Cookie": "portal_session=test-session; Path=/; Secure; HttpOnly"])!
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: Data("{\"ok\":\(valid)}".utf8))
    client?.urlProtocolDidFinishLoading(self)
  }
  override func stopLoading() {}
}

/// Sign-in opens a private browser session and accepts only its own callback (RD-69).
@MainActor
final class SignInTests: XCTestCase {
  private func client() -> APIClient {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [SignInProtocol.self]
    return APIClient(
      baseURL: URL(string: "https://\(UUID().uuidString.lowercased()).example.test")!,
      configuration: configuration)
  }

  private enum Callback {
    case valid, wrongState, emptyCode, otherScheme, otherHost, otherPath, duplicate(String),
      missing(String)
  }

  private func signIn(_ callback: Callback) -> SignIn {
    SignIn(
      authentication: WebAuthentication { url, completion in
        XCTAssertEqual(url.path, "/auth/desktop")
        let fields = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard let challenge = fields.first(where: { $0.name == "challenge" })?.value,
          let state = fields.first(where: { $0.name == "state" })?.value
        else {
          XCTFail("The sign-in page was opened without a challenge and state: \(url)")
          return .init(start: { false }, cancel: {})
        }
        var scheme = "qm-desktop"
        var host = "auth"
        var path = "/callback"
        var items: [URLQueryItem] = [
          .init(name: "state", value: state), .init(name: "code", value: challenge + ":" + state),
        ]
        switch callback {
        case .valid: break
        case .wrongState: items[0].value = "wrong"
        case .emptyCode: items[1].value = ""
        case .otherScheme: scheme = "qm"
        case .otherHost: host = "other"
        case .otherPath: path = "/other"
        case .duplicate(let name): items.append(.init(name: name, value: "duplicate"))
        case .missing(let name): items.removeAll { $0.name == name }
        }
        var parts = URLComponents(string: "\(scheme)://\(host)\(path)")!
        parts.queryItems = items
        return .init(
          start: {
            completion(parts.url, nil)
            return true
          }, cancel: {})
      })
  }

  func testSignInUsesAPrivateBrowserSession() throws {
    let signIn = SignIn()
    let authentication = try XCTUnwrap(
      Mirror(reflecting: signIn).children.first { $0.label == "authentication" }?.value)
    let ephemeral = Mirror(reflecting: authentication).children.first { $0.label == "ephemeral" }
    XCTAssertEqual(ephemeral?.value as? Bool, true)
  }

  func testMatchingStateAndCodeAreRedeemedWithTheVerifier() async throws {
    let client = client()
    defer { client.signOut() }
    let host = client.baseURL.host ?? ""
    try await signIn(.valid).authenticate(client: client)
    XCTAssertEqual(SignInProtocol.redemptions.withLock { $0[host] }, 1)
    XCTAssertEqual(client.vault.read(), "test-session")
  }

  func testOtherCallbacksCannotCreateASession() async {
    let callbacks: [Callback] = [
      .wrongState, .emptyCode, .otherScheme, .otherHost, .otherPath, .duplicate("state"), .duplicate("code"),
      .missing("state"), .missing("code"),
    ]
    for callback in callbacks {
      let client = client()
      let host = client.baseURL.host ?? ""
      do {
        try await signIn(callback).authenticate(client: client)
        XCTFail("Callback \(callback) created a session")
      } catch {}
      XCTAssertEqual(
        SignInProtocol.redemptions.withLock { $0[host] }, nil, "\(callback)")
      XCTAssertFalse(client.hasSession, "\(callback)")
      XCTAssertNil(client.vault.read(), "\(callback)")
    }
  }
}
