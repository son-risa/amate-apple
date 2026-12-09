import AppKit
import Observation

/// The menu bar app's sign-in to the AMATE workspace in Info.plist's QMBaseURL.
@MainActor
@Observable
final class MacAccount {
  enum Status: Equatable {
    case signedOut
    case signingIn
    /// The name stays nil until /me answers.
    case signedIn(name: String?)
  }

  /// The part of /me the menu shows. qm's Identity stays in the iOS app with the rest of Models.swift.
  private struct Me: Decodable {
    let user: String
    let displayName: String?
  }

  let client: APIClient
  private let browserSignIn: SignIn
  private(set) var status: Status
  private(set) var failure: String?
  /// The account's user name from /me, which conversation addresses are made from.
  private(set) var user: String?

  init(baseURL: URL, configuration: URLSessionConfiguration = .ephemeral, signIn: SignIn = SignIn()) {
    client = APIClient(baseURL: baseURL, configuration: configuration)
    browserSignIn = signIn
    status = client.hasSession ? .signedIn(name: nil) : .signedOut
  }

  static func configured() -> MacAccount {
    let address = Bundle.main.object(forInfoDictionaryKey: "QMBaseURL") as? String ?? ""
    guard let url = URL(string: address), url.scheme == "https" || url.scheme == "http" else {
      fatalError("QMBaseURL in Info.plist is not a workspace address: \(address)")
    }
    return MacAccount(baseURL: url)
  }

  /// Without a saved session this stays offline.
  func restore() async {
    guard client.hasSession else { return }
    await loadName()
  }

  /// Called after signing out, by hand or because the server ended the session.
  @ObservationIgnored var didSignOut: () -> Void = {}

  /// The user name, asking /me first when it has not answered yet. Nil when signed out.
  func currentUser() async throws -> String? {
    if user == nil, client.hasSession {
      do {
        try await fetchName()
      } catch QMError.signedOut {
        signOut()
        throw QMError.signedOut
      }
    }
    return user
  }

  /// The sign-in in progress. Its id lets a late answer from a cancelled attempt leave a newer one alone.
  private var attempt: (id: UUID, task: Task<Void, Never>)?

  var signInTask: Task<Void, Never>? { attempt?.task }

  func signIn() {
    guard status == .signedOut else { return }
    status = .signingIn
    failure = nil
    // A menu bar app is not active, so the sign-in window would open behind other apps.
    NSApplication.shared.activate()
    let id = UUID()
    attempt = (id, Task { await self.completeSignIn(id) })
  }

  func cancelSignIn() {
    attempt?.task.cancel()
    attempt = nil
    browserSignIn.cancel()
    if status == .signingIn { status = .signedOut }
  }

  func signOut() {
    cancelSignIn()
    client.signOut()
    status = .signedOut
    user = nil
    failure = nil
    didSignOut()
  }

  private func completeSignIn(_ id: UUID) async {
    do {
      try await browserSignIn.authenticate(client: client)
      guard attempt?.id == id else { return }
      status = .signedIn(name: nil)
      await loadName()
    } catch {
      guard attempt?.id == id else { return }
      status = .signedOut
      if !(error is CancellationError) { failure = error.localizedDescription }
    }
    if attempt?.id == id { attempt = nil }
  }

  private func fetchName() async throws {
    let me: Me = try await client.fetch("me")
    let name = me.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    user = me.user
    status = .signedIn(name: name.isEmpty ? me.user : name)
    failure = nil
  }

  private func loadName() async {
    do {
      try await fetchName()
    } catch QMError.signedOut {
      status = .signedOut
      user = nil
      didSignOut()
    } catch is CancellationError {
    } catch {
      failure = error.localizedDescription
    }
  }
}
