import CryptoKit
import Foundation

/// The P-256 key that rust-idp binds the tokens to (RFC 9449). The refresh token only works
/// with the key it was issued for, so the key is kept with the tokens.
public struct DPoPKey: Sendable, Equatable, Codable {
  private let key: P256.Signing.PrivateKey

  public init() { key = P256.Signing.PrivateKey() }

  public init(rawRepresentation: Data) throws {
    key = try P256.Signing.PrivateKey(rawRepresentation: rawRepresentation)
  }

  public init(from decoder: any Decoder) throws {
    try self.init(rawRepresentation: try decoder.singleValueContainer().decode(Data.self))
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(key.rawRepresentation)
  }

  public static func == (a: DPoPKey, b: DPoPKey) -> Bool {
    a.key.rawRepresentation == b.key.rawRepresentation
  }

  /// A proof for one request. rust-idp checks `htu` without the query and fragment.
  /// `accessToken` is given for requests to a resource, which also check its hash (`ath`).
  public func proof(method: String, url: URL, accessToken: String? = nil, now: Date = .now) throws -> String {
    guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
      throw AmateError.invalidResponse
    }
    parts.query = nil
    parts.fragment = nil
    guard let htu = parts.string else { throw AmateError.invalidResponse }

    // x963 is 0x04 || X || Y, 32 bytes each.
    let point = key.publicKey.x963Representation
    let header: [String: Any] = [
      "typ": "dpop+jwt",
      "alg": "ES256",
      "jwk": [
        "kty": "EC", "crv": "P-256",
        "x": point.subdata(in: 1..<33).base64URL,
        "y": point.subdata(in: 33..<65).base64URL,
      ],
    ]
    var payload: [String: Any] = [
      "htm": method,
      "htu": htu,
      "iat": Int(now.timeIntervalSince1970),
      "jti": UUID().uuidString,
    ]
    if let accessToken {
      payload["ath"] = Data(SHA256.hash(data: Data(accessToken.utf8))).base64URL
    }
    let input =
      try JSONSerialization.data(withJSONObject: header, options: .sortedKeys).base64URL + "."
      + JSONSerialization.data(withJSONObject: payload, options: .sortedKeys).base64URL
    let signature = try key.signature(for: Data(input.utf8))
    return input + "." + signature.rawRepresentation.base64URL
  }
}
