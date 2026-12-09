import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Where a pasted or dropped image comes from.
enum ImageSource: Sendable {
  case data(Data)
  case file(URL)
}

/// Why an image was not attached, in words for the panel.
struct AttachRefusal: Error, Equatable, Sendable {
  let message: String

  static var tooLarge: AttachRefusal { .init(message: String(localized: "This image is too large to attach.")) }
  static var unreadable: AttachRefusal { .init(message: String(localized: "This file could not be read.")) }
  static var notAnImage: AttachRefusal { .init(message: String(localized: "This could not be attached as an image.")) }
  static var screenUnavailable: AttachRefusal {
    .init(message: String(localized: "The picture of the screen could not be taken."))
  }
}

/// Turns a pasted or dropped image into a JPEG the assistant can look at: AMATE passes images of
/// up to 5,000,000 bytes to it.
enum ImageShrink {
  enum Failure: Error {
    case notAnImage
    case tooLarge
  }

  static let maximumBytes = 5_000_000
  static let longestSide = 2_000
  /// Larger files and images are refused before they are decoded.
  static let maximumFileBytes = 50_000_000
  static let maximumPixels = 100_000_000

  /// Off the main thread: reads the file if there is one, then makes the JPEG.
  static func prepare(_ source: ImageSource) -> Result<Data, AttachRefusal> {
    let data: Data
    switch source {
    case .data(let bytes):
      data = bytes
    case .file(let url):
      switch readFile(url) {
      case .success(let bytes): data = bytes
      case .failure(let refusal): return .failure(refusal)
      }
    }
    guard data.count <= maximumFileBytes else { return .failure(.tooLarge) }
    do {
      return .success(try jpeg(from: data))
    } catch Failure.tooLarge {
      return .failure(.tooLarge)
    } catch {
      return .failure(.notAnImage)
    }
  }

  /// Reads a pasted or dropped file, looking at its size first.
  static func readFile(_ url: URL) -> Result<Data, AttachRefusal> {
    if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > maximumFileBytes {
      return .failure(.tooLarge)
    }
    guard let data = try? Data(contentsOf: url) else { return .failure(.unreadable) }
    return .success(data)
  }

  static func jpeg(from data: Data) throws -> Data {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) > 0 else {
      throw Failure.notAnImage
    }
    let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
    let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? 0
    guard width * height <= maximumPixels else { throw Failure.tooLarge }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: max(width, height) > 0 ? min(longestSide, max(width, height)) : longestSide,
    ]
    guard let first = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
      throw Failure.notAnImage
    }
    return try jpeg(from: first)
  }

  /// A decoded image, such as a picture of the screen, as a JPEG within the limits.
  static func jpeg(from first: CGImage) throws -> Data {
    guard first.width * first.height <= maximumPixels else { throw Failure.tooLarge }
    for (side, quality) in [(longestSide, 0.85), (longestSide, 0.6), (1_400, 0.6), (1_000, 0.5)] {
      let image = side >= max(first.width, first.height) ? first : resized(first, longestSide: side)
      guard let image, let jpeg = encode(image, quality: quality) else { throw Failure.notAnImage }
      if jpeg.count <= maximumBytes { return jpeg }
    }
    throw Failure.tooLarge
  }

  private static func resized(_ image: CGImage, longestSide: Int) -> CGImage? {
    let scale = Double(longestSide) / Double(max(image.width, image.height))
    let width = max(1, Int((Double(image.width) * scale).rounded()))
    let height = max(1, Int((Double(image.height) * scale).rounded()))
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { return nil }
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()
  }

  private static func encode(_ image: CGImage, quality: Double) -> Data? {
    let data = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
    else { return nil }
    CGImageDestinationAddImage(
      destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    return CGImageDestinationFinalize(destination) ? data as Data : nil
  }
}
