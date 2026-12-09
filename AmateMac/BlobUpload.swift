import CryptoKit
import Foundation

/// An image waiting to go with the next quick request, already made a JPEG.
struct QuickAttachment: Identifiable, Equatable {
  let id = UUID()
  let name: String
  let data: Data
  let mimetype = "image/jpeg"
}

/// Text selected in another app and sent through the Services menu. It goes to the assistant as
/// reference data (surfaceBriefing.state), not as the request itself.
struct QuickSelection: Equatable {
  /// AMATE takes at most this many UTF-16 units of state.
  static let maximumLength = 20_000

  let text: String
  let originalCount: Int
  let shortened: Bool

  init(_ selected: String) {
    var kept = ""
    var length = 0
    for character in selected {
      let size = character.utf16.count
      if length + size > Self.maximumLength { break }
      kept.append(character)
      length += size
    }
    text = kept
    originalCount = selected.count
    shortened = kept.count < selected.count
  }
}

/// POST api/blobs: the bytes go up first, then the turn names them by blobId.
struct BlobUpload {
  struct Blob: Decodable, Equatable {
    let blobId: String
    let sizeBytes: Int
  }

  let session: URLSession
  let redirects: SameOriginRedirects

  @MainActor
  func upload(_ data: Data, client: APIClient) async throws -> Blob {
    let sha = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    var request = try client.request("api/blobs", query: [.init(name: "sha", value: sha)], method: "POST")
    request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
    let (body, response) = try await session.upload(for: request, from: data, delegate: redirects)
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    if status == 401 { throw QMError.signedOut }
    guard (200..<300).contains(status) else {
      throw QMError.message(APIClient.errorMessage(status: status, data: body))
    }
    let blob = try JSONDecoder().decode(Blob.self, from: body)
    guard blob.sizeBytes == data.count else {
      throw QMError.message("AMATE did not receive the whole image. Try again.")
    }
    return blob
  }
}
