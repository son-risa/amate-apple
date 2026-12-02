import Foundation

public enum AmateError: Error, Equatable, Sendable {
  /// A non-success HTTP status, with the OAuth `error` code or the server's `error` field when present.
  case badStatus(Int, String?)
  case invalidResponse
  case invalidDiscovery
  case invalidCallback
  case authorizationDenied(String)
  case missingApprovalScope
  case unsupportedTokenType(String)
  case randomFailed
  /// rust-idp has no passkey for this account to approve with.
  case noPasskey
  /// rust-idp refused the passkey's answer to an approval.
  case passkeyRejected
  /// rust-idp refused an approval because the account is disabled.
  case accountDisabled
}

public protocol HTTPTransport: Sendable {
  func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// Ephemeral session: no cookie store, no cache, and redirects are not followed.
public struct URLSessionTransport: HTTPTransport {
  private static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.httpCookieStorage = nil
    configuration.httpShouldSetCookies = false
    configuration.urlCache = nil
    configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
    return URLSession(configuration: configuration)
  }()

  public init() {}

  public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    let (data, response) = try await Self.session.data(for: request, delegate: NoRedirect())
    guard let http = response as? HTTPURLResponse else { throw AmateError.invalidResponse }
    return (data, http)
  }
}

private final class NoRedirect: NSObject, URLSessionTaskDelegate {
  func urlSession(
    _ session: URLSession, task: URLSessionTask,
    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest
  ) async -> URLRequest? {
    nil
  }
}

struct ErrorBody: Decodable {
  let error: String?
}

func checkStatus(_ data: Data, _ response: HTTPURLResponse) throws {
  guard (200..<300).contains(response.statusCode) else {
    let code = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
    throw AmateError.badStatus(response.statusCode, code)
  }
}

func formBody(_ fields: [(String, String)]) -> Data {
  var allowed = CharacterSet.alphanumerics
  allowed.insert(charactersIn: "-._~")
  let encoded = fields.map { name, value in
    let n = name.addingPercentEncoding(withAllowedCharacters: allowed) ?? name
    let v = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    return "\(n)=\(v)"
  }
  return Data(encoded.joined(separator: "&").utf8)
}
