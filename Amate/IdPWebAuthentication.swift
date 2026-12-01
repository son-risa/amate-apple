// Adapted from yc-software/qm ios/QM/WebAuthentication.swift at 6aded70 (MIT, see upstream/LICENSE-qm).
// Changed: the callback is a claimed https URL instead of a custom scheme, and errors are local.
import AuthenticationServices
import UIKit

enum WebAuthenticationError: Error {
  case busy
  case couldNotOpen
  case noCallback
  /// The system ended the session as cancelled before anyone could have tapped Cancel.
  case closedAtOnce
  /// The system refused the session; the code is shown so the cause can be traced.
  case failed(code: Int)
}

@MainActor
final class IdPWebAuthentication: NSObject, ASWebAuthenticationPresentationContextProviding {
  struct Browser {
    let start: () -> Bool
    let cancel: () -> Void
  }

  /// The system may call this off the main thread, so it must not inherit the main actor.
  typealias Completion = @Sendable (URL?, (any Error)?) -> Void
  typealias Factory = (URL, URL, @escaping Completion) -> Browser

  private struct Pending {
    let id: UUID
    let continuation: CheckedContinuation<URL, any Error>
    let browser: Browser
  }

  private let factory: Factory?
  private let uptime: () -> TimeInterval
  private var pending: Pending?

  /// `factory` replaces the system browser and `uptime` the clock in tests.
  init(factory: Factory? = nil, uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
    self.factory = factory
    self.uptime = uptime
  }

  func cancel() {
    guard let pending else { return }
    finish(pending.id, result: .failure(CancellationError()))
    pending.browser.cancel()
  }

  /// Opens `url` and returns the URL the browser was sent back to on `callback`'s host and path.
  func open(_ url: URL, callback: URL) async throws -> URL {
    try Task.checkCancellation()
    guard pending == nil else { throw WebAuthenticationError.busy }
    guard callback.host() != nil else { throw WebAuthenticationError.couldNotOpen }
    let id = UUID()
    let started = uptime()
    let result = try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        let completion: Completion = { [weak self] url, error in
          Task { @MainActor in
            guard let self else { return }
            let result: Result<URL, any Error>
            if let error {
              result = .failure(Self.normalized(error, after: self.uptime() - started))
            } else if let url {
              result = .success(url)
            } else {
              result = .failure(WebAuthenticationError.noCallback)
            }
            self.finish(id, result: result)
          }
        }
        let browser = factory?(url, callback, completion) ?? makeBrowser(url, callback: callback, completion: completion)
        pending = Pending(id: id, continuation: continuation, browser: browser)
        if !browser.start() {
          finish(id, result: .failure(WebAuthenticationError.couldNotOpen))
          browser.cancel()
        }
      }
    } onCancel: {
      Task { @MainActor [weak self] in
        guard self?.pending?.id == id else { return }
        self?.cancel()
      }
    }
    try Task.checkCancellation()
    return result
  }

  private func finish(_ id: UUID, result: Result<URL, any Error>) {
    guard let pending, pending.id == id else { return }
    self.pending = nil
    pending.continuation.resume(with: result)
  }

  private static func normalized(_ error: any Error, after elapsed: TimeInterval) -> any Error {
    let error = error as NSError
    guard error.domain == ASWebAuthenticationSessionErrorDomain else { return error }
    guard error.code == ASWebAuthenticationSessionError.Code.canceledLogin.rawValue else {
      return WebAuthenticationError.failed(code: error.code)
    }
    // iOS reports some refusals (such as a callback domain it cannot tie to the app) as a cancel
    // without showing anything; a person cannot cancel within a second. A very quick tap on Cancel
    // in the system's consent alert also lands here, which only shows this message instead.
    return elapsed < 1 ? WebAuthenticationError.closedAtOnce : CancellationError()
  }

  private func makeBrowser(_ url: URL, callback: URL, completion: @escaping Completion) -> Browser {
    let session = ASWebAuthenticationSession(
      url: url, callback: .https(host: callback.host() ?? "", path: callback.path()),
      completionHandler: completion)
    session.presentationContextProvider = self
    // Keep no rust-idp session between sign-ins, so signing in after signing out asks for a
    // passkey again instead of reusing the previous person's session.
    session.prefersEphemeralWebBrowserSession = true
    return Browser(start: { session.start() }, cancel: { session.cancel() })
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows).first(where: \.isKeyWindow) ?? ASPresentationAnchor()
  }
}
