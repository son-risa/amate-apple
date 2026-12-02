import Foundation

/// Hands out tokens that are not about to expire. rust-idp rotates the refresh token, so callers
/// that find the tokens expired at the same time share one refresh instead of each sending the old one.
public actor TokenSession {
  private var tokens: Tokens
  private var refreshing: Task<Tokens, any Error>?
  private let client: TokenClient
  private let save: @Sendable (Tokens) async throws -> Void

  public init(tokens: Tokens, client: TokenClient, save: @escaping @Sendable (Tokens) async throws -> Void) {
    self.tokens = tokens
    self.client = client
    self.save = save
  }

  public func current(now: Date = .now) async throws -> Tokens {
    if tokens.expiresAt > now.addingTimeInterval(30) { return tokens }
    return try await refresh(now: now)
  }

  /// Refreshes before the expiry, after the server turned `stale` away. When another caller has
  /// already replaced them, returns the replacement instead of refreshing again.
  public func replace(_ stale: Tokens, now: Date = .now) async throws -> Tokens {
    if tokens != stale { return tokens }
    return try await refresh(now: now)
  }

  /// Calls `call` with current tokens. A 401 can mean the server ended the access token before
  /// its expiry, so the tokens are refreshed and `call` is tried once more; a second 401 is thrown.
  public func withTokens<T>(
    isolation: isolated (any Actor)? = #isolation, _ call: (Tokens) async throws -> T
  ) async throws -> T {
    let tokens = try await current()
    do {
      return try await call(tokens)
    } catch AmateError.badStatus(401, _) {
      return try await call(try await replace(tokens))
    }
  }

  /// The tokens no longer work: refresh was refused, or the server still turned the access token
  /// away after a refresh. A 403 is not one of these: the token works but may not approve.
  public static func endsSession(_ error: any Error) -> Bool {
    switch error {
    case AmateError.badStatus(401, _), AmateError.badStatus(400, "invalid_grant"), AmateError.missingApprovalScope:
      true
    default:
      false
    }
  }

  private func refresh(now: Date) async throws -> Tokens {
    if let refreshing { return try await refreshing.value }
    let task = Task { [client, tokens] in try await client.refresh(tokens, now: now) }
    refreshing = task
    defer { refreshing = nil }
    let fresh = try await task.value
    // Kept in memory even if the keychain write fails: the old refresh token no longer works.
    tokens = fresh
    try await save(fresh)
    return fresh
  }
}
