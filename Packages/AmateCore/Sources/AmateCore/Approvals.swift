import Foundation

/// A sign-in request waiting for this user's answer (`GET /ciba/pending`).
public struct PendingApproval: Decodable, Sendable, Hashable, Identifiable {
  public let id: String
  public let clientID: String
  public let scope: String
  public let bindingMessage: String
  /// Seconds left before the request expires, as of the server's answer. Servers older than
  /// rust-idp #180 do not send it.
  public let expiresIn: Int?

  public init(id: String, clientID: String, scope: String, bindingMessage: String, expiresIn: Int? = nil) {
    self.id = id
    self.clientID = clientID
    self.scope = scope
    self.bindingMessage = bindingMessage
    self.expiresIn = expiresIn
  }

  /// Counted from when the list arrived, so a wrong device clock does not change the time left.
  public func deadline(receivedAt: Date) -> Date? {
    expiresIn.map { receivedAt.addingTimeInterval(TimeInterval($0)) }
  }

  enum CodingKeys: String, CodingKey {
    case id = "auth_req_id"
    case clientID = "client_id"
    case scope
    case bindingMessage = "binding_message"
    case expiresIn = "expires_in"
  }
}

/// What the passkey signs to approve one request.
public struct AssertionOptions: Sendable, Equatable {
  public let challenge: Data
  public let relyingParty: String
  public let allowedCredentials: [Data]
}

/// The passkey's answer, sent as is to `POST /ciba/{id}/approve`.
public struct PasskeyAssertion: Sendable, Equatable {
  public let credentialID: Data
  public let clientDataJSON: Data
  public let authenticatorData: Data
  public let signature: Data
  public let userID: Data?

  public init(credentialID: Data, clientDataJSON: Data, authenticatorData: Data, signature: Data, userID: Data?) {
    self.credentialID = credentialID
    self.clientDataJSON = clientDataJSON
    self.authenticatorData = authenticatorData
    self.signature = signature
    self.userID = userID
  }
}

private struct OptionsBody: Decodable {
  struct Credential: Decodable { let id: String }
  let challenge: String
  let rpId: String
  let allowCredentials: [Credential]?
}

/// Calls rust-idp's approval endpoints. Listing, passkey options and rejecting take the access
/// token with a DPoP proof; approving takes only the passkey's signature.
public struct ApprovalClient: Sendable {
  public let discovery: Discovery
  public let transport: any HTTPTransport

  public init(discovery: Discovery, transport: any HTTPTransport) {
    self.discovery = discovery
    self.transport = transport
  }

  public func pending(_ tokens: Tokens, now: Date = .now) async throws -> [PendingApproval] {
    guard let url = discovery.customEndpoints["ciba_pending"] else { throw AmateError.invalidDiscovery }
    let data = try await send(authorized("GET", url, tokens, now: now))
    let items: [PendingApproval]
    do {
      items = try JSONDecoder().decode([PendingApproval].self, from: data)
    } catch {
      throw AmateError.invalidResponse
    }
    // The id goes into the path of the later requests.
    guard items.allSatisfy({ Self.wellFormed($0.id) }) else { throw AmateError.invalidResponse }
    return items
  }

  public func passkeyOptions(for id: String, _ tokens: Tokens, now: Date = .now) async throws -> AssertionOptions {
    let data: Data
    do {
      data = try await send(authorized("POST", try url(id, "passkey-options"), tokens, now: now))
    } catch AmateError.badStatus(400, _) {
      // rust-idp's only 400 here is "no passkey".
      throw AmateError.noPasskey
    }
    guard let body = try? JSONDecoder().decode(OptionsBody.self, from: data),
      let challenge = Data(base64URL: body.challenge), !challenge.isEmpty,
      // The app may only use passkeys for the issuer's host (webcredentials in the entitlements).
      body.rpId == discovery.issuer.host()
    else {
      throw AmateError.invalidResponse
    }
    var credentials: [Data] = []
    for credential in body.allowCredentials ?? [] {
      guard let id = Data(base64URL: credential.id) else { throw AmateError.invalidResponse }
      credentials.append(id)
    }
    return AssertionOptions(challenge: challenge, relyingParty: body.rpId, allowedCredentials: credentials)
  }

  public func approve(_ id: String, with assertion: PasskeyAssertion) async throws {
    var request = URLRequest(url: try url(id, "approve"))
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    var response: [String: String] = [
      "clientDataJSON": assertion.clientDataJSON.base64URL,
      "authenticatorData": assertion.authenticatorData.base64URL,
      "signature": assertion.signature.base64URL,
    ]
    response["userHandle"] = assertion.userID?.base64URL
    request.httpBody = try JSONSerialization.data(
      withJSONObject: ["id": assertion.credentialID.base64URL, "response": response] as [String: Any])
    do {
      _ = try await send(request)
    } catch AmateError.badStatus(let status, _) where status == 400 || status == 401 {
      // No access token is sent here, so these mean the passkey's answer was refused.
      throw AmateError.passkeyRejected
    }
  }

  public func reject(_ id: String, _ tokens: Tokens, now: Date = .now) async throws {
    _ = try await send(authorized("POST", try url(id, "reject"), tokens, now: now))
  }

  /// Same rule as rust-idp's `AuthReqId::well_formed`.
  static func wellFormed(_ id: String) -> Bool {
    (1...128).contains(id.utf8.count) && !id.hasPrefix("__")
      && id.utf8.allSatisfy { $0.isASCIIAlphanumeric || $0 == UInt8(ascii: "-") || $0 == UInt8(ascii: "_") }
  }

  /// rust-idp checks `htu` against the issuer followed by the route's path.
  private func url(_ id: String, _ action: String) throws -> URL {
    guard Self.wellFormed(id) else { throw AmateError.invalidResponse }
    return discovery.issuer.appending(path: "ciba/\(id)/\(action)")
  }

  private func authorized(_ method: String, _ url: URL, _ tokens: Tokens, now: Date) throws -> URLRequest {
    var request = URLRequest(url: url)
    request.httpMethod = method
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue("DPoP \(tokens.accessToken)", forHTTPHeaderField: "Authorization")
    request.setValue(
      try tokens.key.proof(method: method, url: url, accessToken: tokens.accessToken, now: now),
      forHTTPHeaderField: "DPoP")
    return request
  }

  private func send(_ request: URLRequest) async throws -> Data {
    let (data, response) = try await transport.send(request)
    try checkStatus(data, response)
    return data
  }
}

extension UInt8 {
  fileprivate var isASCIIAlphanumeric: Bool {
    (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(self) || (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains(self)
      || (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(self)
  }
}

extension Data {
  init?(base64URL: String) {
    var s = base64URL.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    s += String(repeating: "=", count: (4 - s.count % 4) % 4)
    self.init(base64Encoded: s)
  }
}
