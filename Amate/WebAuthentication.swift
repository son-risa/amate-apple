// Adapted from yc-software/qm ios/QM/WebAuthentication.swift at 6aded70 (MIT, see upstream/LICENSE-qm).
// Changed: the callback is a claimed https URL instead of a custom scheme, and errors are local.
import AuthenticationServices
import UIKit

enum WebAuthenticationError: Error {
  case busy
  case couldNotOpen
  case noCallback
}

@MainActor
final class WebAuthentication: NSObject, ASWebAuthenticationPresentationContextProviding {
  private struct Pending {
    let id: UUID
    let continuation: CheckedContinuation<URL, any Error>
    let session: ASWebAuthenticationSession
  }

  private var pending: Pending?

  func cancel() {
    guard let pending else { return }
    finish(pending.id, result: .failure(CancellationError()))
    pending.session.cancel()
  }

  /// Opens `url` and returns the URL the browser was sent back to on `callback`'s host and path.
  func open(_ url: URL, callback: URL) async throws -> URL {
    try Task.checkCancellation()
    guard pending == nil else { throw WebAuthenticationError.busy }
    guard let host = callback.host() else { throw WebAuthenticationError.couldNotOpen }
    let id = UUID()
    let result = try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        let session = ASWebAuthenticationSession(
          url: url, callback: .https(host: host, path: callback.path())
        ) { [weak self] url, error in
          Task { @MainActor in
            let result: Result<URL, any Error>
            if let error {
              result = .failure(Self.normalized(error))
            } else if let url {
              result = .success(url)
            } else {
              result = .failure(WebAuthenticationError.noCallback)
            }
            self?.finish(id, result: result)
          }
        }
        session.presentationContextProvider = self
        // Share Safari's cookies so an existing rust-idp session can skip the login form.
        session.prefersEphemeralWebBrowserSession = false
        pending = Pending(id: id, continuation: continuation, session: session)
        if !session.start() {
          finish(id, result: .failure(WebAuthenticationError.couldNotOpen))
          session.cancel()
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

  private static func normalized(_ error: any Error) -> any Error {
    let error = error as NSError
    if error.domain == ASWebAuthenticationSessionErrorDomain,
      error.code == ASWebAuthenticationSessionError.Code.canceledLogin.rawValue
    {
      return CancellationError()
    }
    return error
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows).first(where: \.isKeyWindow) ?? ASPresentationAnchor()
  }
}
