// Adapted from yc-software/qm ios/QMTests/WebAuthenticationTests.swift at 6aded70 (MIT, see upstream/LICENSE-qm).
// Changed: https callbacks, and three cases for cancellation timing and off-main completion.
import AuthenticationServices
import XCTest

@testable import Amate

@MainActor
final class IdPWebAuthenticationTests: XCTestCase {
  private let provider = URL(string: "https://provider.example/authorize")!
  private let redirect = URL(string: "https://app.example/oauth/ios/callback")!
  private let callback = URL(string: "https://app.example/oauth/ios/callback?code=test")!

  func testExplicitCancelCompletesWithoutBrowserCallbackAndIgnoresLateCallback() async throws {
    let started = expectation(description: "Browser started")
    var completion: IdPWebAuthentication.Completion?
    var cancellations = 0
    let authentication = IdPWebAuthentication { _, _, reply in
      completion = reply
      return .init(
        start: {
          started.fulfill()
          return true
        }, cancel: { cancellations += 1 })
    }
    let attempt = Task { try await authentication.open(provider, callback: redirect) }
    await fulfillment(of: [started], timeout: 2)
    authentication.cancel()
    do {
      _ = try await attempt.value
      XCTFail("Cancelled authorization succeeded")
    } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
    XCTAssertEqual(cancellations, 1)
    completion?(callback, nil)
    authentication.cancel()
    await Task.yield()
    XCTAssertEqual(cancellations, 1)
  }

  func testStartFailureAndLateCallbackDoNotSettleNextAttempt() async throws {
    var callbacks: [IdPWebAuthentication.Completion] = []
    let secondStarted = expectation(description: "Second browser started")
    let authentication = IdPWebAuthentication { _, _, reply in
      callbacks.append(reply)
      let index = callbacks.count
      return .init(
        start: {
          if index == 2 { secondStarted.fulfill() }
          return index == 2
        }, cancel: {})
    }
    do {
      _ = try await authentication.open(provider, callback: redirect)
      XCTFail("Failed start succeeded")
    } catch {}
    let second = Task { try await authentication.open(provider, callback: redirect) }
    await fulfillment(of: [secondStarted], timeout: 2)
    callbacks[0](nil, CancellationError())
    let expected = URL(string: "https://app.example/oauth/ios/callback?code=second")!
    callbacks[1](expected, nil)
    let result = try await second.value
    XCTAssertEqual(result, expected)
    callbacks[1](callback, nil)
    await Task.yield()
  }

  func testTaskCancellationDismissesBrowserAndCompletesWithoutCallback() async {
    let started = expectation(description: "Browser started")
    var cancellations = 0
    let authentication = IdPWebAuthentication { _, _, _ in
      .init(
        start: {
          started.fulfill()
          return true
        }, cancel: { cancellations += 1 })
    }
    let attempt = Task { try await authentication.open(provider, callback: redirect) }
    await fulfillment(of: [started], timeout: 2)
    attempt.cancel()
    do {
      _ = try await attempt.value
      XCTFail("Cancelled task succeeded")
    } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
    XCTAssertEqual(cancellations, 1)
  }

  /// A clock that reads `start` when the session opens and `end` when it finishes.
  private func uptime(_ start: TimeInterval, _ end: TimeInterval) -> () -> TimeInterval {
    var readings = [start, end]
    return { readings.count > 1 ? readings.removeFirst() : readings[0] }
  }

  private func systemError(_ code: ASWebAuthenticationSessionError.Code, after seconds: TimeInterval) async -> (any Error)? {
    await failure(NSError(domain: ASWebAuthenticationSessionErrorDomain, code: code.rawValue), after: seconds)
  }

  private func failure(_ error: NSError, after seconds: TimeInterval) async -> (any Error)? {
    let authentication = IdPWebAuthentication(
      factory: { _, _, reply in
        .init(
          start: {
            reply(nil, error)
            return true
          }, cancel: {})
      }, uptime: uptime(100, 100 + seconds))
    do {
      _ = try await authentication.open(provider, callback: redirect)
      return nil
    } catch {
      return error
    }
  }

  func testCancelRightAfterOpeningIsReportedAsNotOpened() async {
    let error = await systemError(.canceledLogin, after: 0.2)
    guard case WebAuthenticationError.closedAtOnce? = error as? WebAuthenticationError else {
      return XCTFail("Unexpected error: \(String(describing: error))")
    }
  }

  func testOtherSystemErrorsKeepTheirCode() async {
    let error = await systemError(.presentationContextInvalid, after: 0.2)
    guard case WebAuthenticationError.failed(let code)? = error as? WebAuthenticationError else {
      return XCTFail("Unexpected error: \(String(describing: error))")
    }
    XCTAssertEqual(code, ASWebAuthenticationSessionError.Code.presentationContextInvalid.rawValue)
  }

  func testErrorsFromOtherDomainsPassThrough() async {
    let error = await failure(NSError(domain: "other", code: 1), after: 0.2) as? NSError
    XCTAssertEqual(error?.domain, "other")
    XCTAssertEqual(error?.code, 1)
  }

  func testSystemCancelIsNormalizedToCancellation() async {
    let authentication = IdPWebAuthentication(factory: { _, _, reply in
      .init(
        start: {
          reply(
            nil,
            NSError(
              domain: ASWebAuthenticationSessionErrorDomain,
              code: ASWebAuthenticationSessionError.Code.canceledLogin.rawValue))
          return true
        }, cancel: {})
    }, uptime: uptime(100, 105))
    do {
      _ = try await authentication.open(provider, callback: redirect)
      XCTFail("Cancelled authorization succeeded")
    } catch is CancellationError {
    } catch {
      XCTFail("Unexpected error: \(error)")
    }
  }

  func testOpenFromCancelledTaskThrowsWithoutMakingBrowser() async {
    var made = 0
    let authentication = IdPWebAuthentication { _, _, _ in
      made += 1
      return .init(start: { true }, cancel: {})
    }
    let attempt = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return try await authentication.open(provider, callback: redirect)
    }
    do {
      _ = try await attempt.value
      XCTFail("Cancelled task succeeded")
    } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
    XCTAssertEqual(made, 0)
  }

  func testTaskCancelledWhileStartingDismissesBrowser() async {
    final class Box { var task: Task<URL, any Error>? }
    let box = Box()
    var cancellations = 0
    let authentication = IdPWebAuthentication { _, _, _ in
      .init(
        start: {
          box.task?.cancel()
          return true
        }, cancel: { cancellations += 1 })
    }
    box.task = Task { try await authentication.open(provider, callback: redirect) }
    do {
      _ = try await box.task!.value
      XCTFail("Cancelled task succeeded")
    } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
    XCTAssertEqual(cancellations, 1)
  }

  func testCompletionFromAnotherThreadReturnsTheURL() async throws {
    let expected = callback
    let authentication = IdPWebAuthentication { _, _, reply in
      .init(
        start: {
          DispatchQueue.global().async { reply(expected, nil) }
          return true
        }, cancel: {})
    }
    let result = try await authentication.open(provider, callback: redirect)
    XCTAssertEqual(result, expected)
  }
}
