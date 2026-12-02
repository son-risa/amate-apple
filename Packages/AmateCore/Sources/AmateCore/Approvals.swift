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
  /// What the client asks to be allowed (RFC 9396). Nil when the request has none or the app cannot
  /// read them; the binding message is then all there is to show.
  public let authorizationDetails: [AuthorizationDetail]?
  /// The request has details the app cannot read, so the person is told part of it is not shown.
  public let authorizationDetailsUnreadable: Bool

  public init(
    id: String, clientID: String, scope: String, bindingMessage: String, expiresIn: Int? = nil,
    authorizationDetails: [AuthorizationDetail]? = nil, authorizationDetailsUnreadable: Bool = false
  ) {
    self.id = id
    self.clientID = clientID
    self.scope = scope
    self.bindingMessage = bindingMessage
    self.expiresIn = expiresIn
    self.authorizationDetails = authorizationDetails
    self.authorizationDetailsUnreadable = authorizationDetailsUnreadable
  }

  public init(from decoder: any Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    id = try c.decode(String.self, forKey: .id)
    clientID = try c.decode(String.self, forKey: .clientID)
    scope = try c.decode(String.self, forKey: .scope)
    bindingMessage = try c.decode(String.self, forKey: .bindingMessage)
    expiresIn = try c.decodeIfPresent(Int.self, forKey: .expiresIn)
    // Unreadable details must not hide the request: it can still be answered by its binding message.
    switch try? c.decodeIfPresent(JSONValue.self, forKey: .authorizationDetails) {
    case nil, .null?, .array([])?:
      authorizationDetails = nil
      authorizationDetailsUnreadable = false
    case let value?:
      authorizationDetails = AuthorizationDetail.list(value)
      authorizationDetailsUnreadable = authorizationDetails == nil
    }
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
    case authorizationDetails = "authorization_details"
  }
}

/// One entry of a request's `authorization_details`. rust-idp passes the client's JSON through and
/// each type has its own members, so the app shows the type and the members as text.
///
/// The text comes from the client, so control and format characters (line breaks, bidirectional
/// overrides such as U+202E) are shown as `\u{…}` rather than allowed to rearrange what is read,
/// and long or many fields are cut short.
public struct AuthorizationDetail: Sendable, Hashable {
  public static let maxFields = 20
  public static let maxLength = 300

  public struct Field: Sendable, Hashable {
    public let name: String
    public let value: String
    /// The name or value was longer than `maxLength`; it ends in "…".
    public let shortened: Bool

    public init(name: String, value: String, shortened: Bool = false) {
      self.name = name
      self.value = value
      self.shortened = shortened
    }
  }

  public let type: String
  /// The members other than `type`, by name. A string shows as is; anything else as compact JSON.
  public let fields: [Field]
  /// Members left out beyond `maxFields`.
  public let omittedFields: Int

  public init(type: String, fields: [Field], omittedFields: Int = 0) {
    self.type = type
    self.fields = fields
    self.omittedFields = omittedFields
  }

  /// Control and format characters as `\u{XXXX}`, then at most `maxLength` characters.
  static func visible(_ text: String) -> (text: String, shortened: Bool) {
    var out = String.UnicodeScalarView()
    for scalar in text.unicodeScalars {
      switch scalar.properties.generalCategory {
      case .control, .format:
        out.append(contentsOf: String(format: "\\u{%04X}", scalar.value).unicodeScalars)
      default:
        out.append(scalar)
      }
    }
    let visible = String(out)
    guard visible.count > maxLength else { return (visible, false) }
    return (visible.prefix(maxLength) + "…", true)
  }

  /// Nil unless the value is a non-empty array of objects that each have a string `type`, so a
  /// partly readable list is not shown as if it were the whole request.
  static func list(_ value: JSONValue) -> [AuthorizationDetail]? {
    guard case .array(let items) = value, !items.isEmpty else { return nil }
    var details: [AuthorizationDetail] = []
    for item in items {
      guard case .object(let members) = item, case .string(let type)? = members["type"], !type.isEmpty else {
        return nil
      }
      let others = members.filter { $0.key != "type" }.sorted { $0.key < $1.key }
      let fields = others.prefix(maxFields).map { name, value in
        let shownName = visible(name)
        let shownValue: (text: String, shortened: Bool)
        if case .string(let text) = value {
          shownValue = visible(text)
        } else {
          shownValue = visible(value.json)
        }
        return Field(
          name: shownName.text, value: shownValue.text, shortened: shownName.shortened || shownValue.shortened)
      }
      details.append(
        AuthorizationDetail(
          type: visible(type).text, fields: fields, omittedFields: max(0, others.count - maxFields)))
    }
    return details
  }
}

enum JSONValue: Decodable, Hashable {
  case null
  case bool(Bool)
  case integer(Int64)
  case number(Double)
  case string(String)
  case array([JSONValue])
  case object([String: JSONValue])

  init(from decoder: any Decoder) throws {
    let c = try decoder.singleValueContainer()
    // Bool before the numbers, so true is not read as 1.
    if c.decodeNil() {
      self = .null
    } else if let value = try? c.decode(Bool.self) {
      self = .bool(value)
    } else if let value = try? c.decode(Int64.self) {
      self = .integer(value)
    } else if let value = try? c.decode(Double.self) {
      self = .number(value)
    } else if let value = try? c.decode(String.self) {
      self = .string(value)
    } else if let value = try? c.decode([JSONValue].self) {
      self = .array(value)
    } else {
      self = .object(try c.decode([String: JSONValue].self))
    }
  }

  /// Members in name order, so the same value always reads the same.
  var json: String {
    switch self {
    case .null: "null"
    case .bool(let value): value ? "true" : "false"
    case .integer(let value): String(value)
    case .number(let value): String(value)
    case .string(let value): Self.quoted(value)
    case .array(let items): "[" + items.map(\.json).joined(separator: ",") + "]"
    case .object(let members):
      "{" + members.sorted { $0.key < $1.key }.map { Self.quoted($0.key) + ":" + $0.value.json }
        .joined(separator: ",") + "}"
    }
  }

  private static func quoted(_ text: String) -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .withoutEscapingSlashes
    return (try? encoder.encode(text)).map { String(decoding: $0, as: UTF8.self) } ?? "\"\""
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
    } catch AmateError.badStatus(403, _) {
      throw AmateError.accountDisabled
    }
  }

  public func reject(_ id: String, _ tokens: Tokens, now: Date = .now) async throws {
    _ = try await send(authorized("POST", try url(id, "reject"), tokens, now: now))
  }

  /// Tells rust-idp to send this device's FCM token a notice of each new request for the user.
  public func registerDevice(_ pushToken: String, _ tokens: Tokens, now: Date = .now) async throws {
    try await sendPushToken("POST", ["token": pushToken, "platform": "ios"], tokens, now: now)
  }

  /// Stops the notices. Needs a working access token, so it goes before the tokens are revoked.
  public func unregisterDevice(_ pushToken: String, _ tokens: Tokens, now: Date = .now) async throws {
    try await sendPushToken("DELETE", ["token": pushToken], tokens, now: now)
  }

  private func sendPushToken(_ method: String, _ body: [String: String], _ tokens: Tokens, now: Date) async throws {
    guard let url = discovery.customEndpoints["fcm_token"] else { throw AmateError.invalidDiscovery }
    var request = try authorized(method, url, tokens, now: now)
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONSerialization.data(withJSONObject: body)
    _ = try await send(request)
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
