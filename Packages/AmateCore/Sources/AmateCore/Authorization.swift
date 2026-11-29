import CryptoKit
import Foundation
import Security

public enum PKCE {
  /// 32 random bytes, base64url without padding.
  public static func randomToken() throws -> String {
    var bytes = [UInt8](repeating: 0, count: 32)
    guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
      throw AmateError.randomFailed
    }
    return Data(bytes).base64URL
  }

  /// RFC 7636 S256.
  public static func challenge(for verifier: String) -> String {
    Data(SHA256.hash(data: Data(verifier.utf8))).base64URL
  }
}

/// One authorization code request with PKCE, and the check of its callback.
public struct AuthorizationRequest: Sendable {
  public let url: URL
  public let issuer: URL
  public let redirectURI: URL
  public let scope: String
  public let state: String
  public let verifier: String

  public static func make(
    discovery: Discovery, clientID: String, redirectURI: URL, scope: String,
    random: () throws -> String = PKCE.randomToken
  ) throws -> AuthorizationRequest {
    let state = try random()
    let verifier = try random()
    var components = URLComponents(url: discovery.authorizationEndpoint, resolvingAgainstBaseURL: false)
    guard components != nil else { throw AmateError.invalidDiscovery }
    components!.queryItems = (components!.queryItems ?? []) + [
      URLQueryItem(name: "response_type", value: "code"),
      URLQueryItem(name: "client_id", value: clientID),
      URLQueryItem(name: "redirect_uri", value: redirectURI.absoluteString),
      URLQueryItem(name: "scope", value: scope),
      URLQueryItem(name: "state", value: state),
      URLQueryItem(name: "code_challenge", value: PKCE.challenge(for: verifier)),
      URLQueryItem(name: "code_challenge_method", value: "S256"),
    ]
    guard let url = components!.url else { throw AmateError.invalidDiscovery }
    return AuthorizationRequest(
      url: url, issuer: discovery.issuer, redirectURI: redirectURI, scope: scope, state: state,
      verifier: verifier)
  }

  /// Returns the code when the callback is for this request: same scheme, host and path as the
  /// redirect URI, exactly one `state` equal to ours, and exactly one non-empty `code`.
  public func code(from callback: URL) throws -> String {
    guard callback.scheme?.lowercased() == redirectURI.scheme?.lowercased(),
      callback.host()?.lowercased() == redirectURI.host()?.lowercased(),
      callback.port == redirectURI.port,
      callback.path() == redirectURI.path(),
      let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems
    else {
      throw AmateError.invalidCallback
    }
    func single(_ name: String) throws -> String? {
      let values = items.filter { $0.name == name }
      guard values.count <= 1 else { throw AmateError.invalidCallback }
      return values.first.map { $0.value ?? "" }
    }
    guard try single("state") == state else { throw AmateError.invalidCallback }
    // RFC 9207: when the server names itself, it must be the issuer we asked.
    if let iss = try single("iss"), iss != issuer.absoluteString {
      throw AmateError.invalidCallback
    }
    if let error = try single("error") {
      throw AmateError.authorizationDenied(error)
    }
    guard let code = try single("code"), !code.isEmpty else { throw AmateError.invalidCallback }
    return code
  }
}

extension Data {
  var base64URL: String {
    base64EncodedString().replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
  }
}
