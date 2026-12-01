import Foundation

/// The parts of rust-idp's OpenID discovery document the app uses.
public struct Discovery: Decodable, Sendable, Equatable {
  public let issuer: URL
  public let authorizationEndpoint: URL
  public let tokenEndpoint: URL
  public let revocationEndpoint: URL?
  /// rust-idp's extra endpoints, such as `ciba_pending`, `ciba_history` and `fcm_token`.
  public let customEndpoints: [String: URL]

  enum CodingKeys: String, CodingKey {
    case issuer
    case authorizationEndpoint = "authorization_endpoint"
    case tokenEndpoint = "token_endpoint"
    case revocationEndpoint = "revocation_endpoint"
    case customEndpoints = "custom_endpoints"
  }

  public init(from decoder: any Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    issuer = try c.decode(URL.self, forKey: .issuer)
    authorizationEndpoint = try c.decode(URL.self, forKey: .authorizationEndpoint)
    tokenEndpoint = try c.decode(URL.self, forKey: .tokenEndpoint)
    revocationEndpoint = try c.decodeIfPresent(URL.self, forKey: .revocationEndpoint)
    customEndpoints = try c.decodeIfPresent([String: URL].self, forKey: .customEndpoints) ?? [:]
  }

  public static func fetch(issuer: URL, transport: any HTTPTransport) async throws -> Discovery {
    var request = URLRequest(url: issuer.appending(path: ".well-known/openid-configuration"))
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    let (data, response) = try await transport.send(request)
    try checkStatus(data, response)
    let discovery: Discovery
    do {
      discovery = try JSONDecoder().decode(Discovery.self, from: data)
    } catch {
      throw AmateError.invalidDiscovery
    }
    // OpenID Connect Discovery 1.0 section 4.3: the issuer must match the one asked for.
    guard discovery.issuer.absoluteString == issuer.absoluteString,
      ([discovery.authorizationEndpoint, discovery.tokenEndpoint] + [discovery.revocationEndpoint].compactMap { $0 }
        + discovery.customEndpoints.values)
        .allSatisfy({ $0.scheme == "https" })
    else {
      throw AmateError.invalidDiscovery
    }
    return discovery
  }
}
