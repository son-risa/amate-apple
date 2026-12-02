import Foundation

/// rust-idp's FCM message is only a signal: its data names the request, which is then read from
/// `/ciba/pending` so nothing about it passes through FCM and APNs.
public enum PushMessage {
  /// The `auth_req_id` of a `ciba_request` message, or nil for anything else.
  public static func requestID(from data: [AnyHashable: Any]) -> String? {
    guard data["type"] as? String == "ciba_request", let id = data["auth_req_id"] as? String,
      ApprovalClient.wellFormed(id)
    else { return nil }
    return id
  }
}

/// Which FCM token rust-idp has for this device, so a token is sent once, and sent again when FCM
/// changes it, when sending failed, or when someone signs in after a sign-out.
public struct PushTokenRegistration: Sendable, Equatable {
  /// The token FCM gave last.
  public private(set) var latest: String?
  private var registered: String?
  private var sending: String?

  public init() {}

  public mutating func received(_ token: String) {
    latest = token
  }

  /// The token to send now, or nil when rust-idp has it or a send is under way. Each token this
  /// returns must be passed back to `finished`.
  public mutating func next() -> String? {
    guard let latest, latest != registered, sending == nil else { return nil }
    sending = latest
    return latest
  }

  public mutating func finished(_ token: String, registered ok: Bool) {
    sending = nil
    if ok { registered = token }
  }

  public mutating func signedOut() {
    registered = nil
    sending = nil
  }
}

extension TokenClient {
  /// Ends the sign-in on the server: stops this device's notices, then revokes the tokens. Both are
  /// best effort, since the device forgets the tokens either way. The order matters: unregistering
  /// takes the access token, which revoking ends.
  public func signOut(
    _ tokens: Tokens, unregistering pushToken: String?, from approvals: ApprovalClient, now: Date = .now
  ) async {
    var tokens = tokens
    if let pushToken {
      if tokens.expiresAt <= now.addingTimeInterval(30), let fresh = try? await refresh(tokens, now: now) {
        tokens = fresh
      }
      try? await approvals.unregisterDevice(pushToken, tokens, now: now)
    }
    try? await revoke(tokens)
  }
}
