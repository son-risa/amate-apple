import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Turns a pasted or dropped image into a JPEG the assistant can look at: AMATE passes images of
/// up to 5,000,000 bytes to it.
enum ImageShrink {
  static let maximumBytes = 5_000_000
  static let longestSide = 2_000

  /// Nil when the data is not an image ImageIO can read.
  static func jpeg(from data: Data) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) > 0 else {
      return nil
    }
    for (side, quality) in [(longestSide, 0.85), (longestSide, 0.6), (1_400, 0.6), (1_000, 0.5)] {
      guard let image = scaled(source, longestSide: side), let jpeg = encode(image, quality: quality) else {
        return nil
      }
      if jpeg.count <= maximumBytes { return jpeg }
    }
    return nil
  }

  private static func scaled(_ source: CGImageSource, longestSide: Int) -> CGImage? {
    let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? longestSide
    let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? longestSide
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: min(longestSide, max(width, height)),
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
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
