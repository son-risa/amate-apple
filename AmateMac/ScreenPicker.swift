import AppKit
import ScreenCaptureKit

/// What the request panel needs of the screen picker, so a test can stand in for the system's picker.
@MainActor
protocol ScreenPicking: AnyObject {
  var isPicking: Bool { get }
  func pick(_ deliver: @escaping (Result<Data, AttachRefusal>?) -> Void)
}

/// Takes one picture of a window or display chosen in the system's content picker. The person
/// chooses exactly what is captured; AMATE does not list or read other windows itself.
@MainActor
final class ScreenPicker: NSObject, SCContentSharingPickerObserver, ScreenPicking {
  /// Nil when the person cancelled.
  private var deliver: ((Result<Data, AttachRefusal>?) -> Void)?
  private(set) var isPicking = false

  /// Does nothing while the picker is already open.
  func pick(_ deliver: @escaping (Result<Data, AttachRefusal>?) -> Void) {
    guard !isPicking else { return }
    isPicking = true
    self.deliver = deliver
    let picker = SCContentSharingPicker.shared
    picker.defaultConfiguration = Self.configuration(excluding: Bundle.main.bundleIdentifier)
    picker.add(self)
    picker.isActive = true
    picker.present()
  }

  /// One window or one display, never AMATE's own windows.
  nonisolated static func configuration(excluding own: String?) -> SCContentSharingPickerConfiguration {
    var configuration = SCContentSharingPickerConfiguration()
    configuration.allowedPickerModes = [.singleWindow, .singleDisplay]
    if let own { configuration.excludedBundleIDs = [own] }
    return configuration
  }

  /// The size to capture at: the content's pixels, its longest side at most what ImageShrink keeps.
  nonisolated static func captureSize(points: CGSize, scale: CGFloat) -> (width: Int, height: Int) {
    let width = points.width * scale
    let height = points.height * scale
    let fit = min(1, CGFloat(ImageShrink.longestSide) / max(width, height, 1))
    return (max(1, Int((width * fit).rounded())), max(1, Int((height * fit).rounded())))
  }

  private func finish(_ result: Result<Data, AttachRefusal>?) {
    guard isPicking else { return }
    isPicking = false
    let picker = SCContentSharingPicker.shared
    picker.remove(self)
    picker.isActive = false
    let deliver = self.deliver
    self.deliver = nil
    deliver?(result)
  }

  nonisolated func contentSharingPicker(
    _ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?
  ) {
    nonisolated(unsafe) let filter = filter
    Task {
      let result = await Self.capture(filter)
      await self.finish(result)
    }
  }

  nonisolated func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
    Task { await self.finish(nil) }
  }

  nonisolated func contentSharingPickerStartDidFailWithError(_ error: any Error) {
    Task { await self.finish(.failure(.screenUnavailable)) }
  }

  private nonisolated static func capture(_ filter: SCContentFilter) async -> Result<Data, AttachRefusal> {
    let size = captureSize(points: filter.contentRect.size, scale: CGFloat(filter.pointPixelScale))
    let configuration = SCStreamConfiguration()
    configuration.width = size.width
    configuration.height = size.height
    configuration.showsCursor = false
    do {
      let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
      return .success(try ImageShrink.jpeg(from: image))
    } catch ImageShrink.Failure.tooLarge {
      return .failure(.tooLarge)
    } catch {
      return .failure(.screenUnavailable)
    }
  }
}
