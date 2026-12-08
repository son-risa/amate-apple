import UIKit
import UserNotifications

/// The app's delegate for notices, in place of upstream's QMAppDelegate (removed by patch 0001).
/// Hands the APNs token to AMATE for its reply notices, and a tapped notice opens its conversation.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
  /// Lazy because AppModel reads the keychain once when made, and in UI tests AmateApp saves the
  /// session there first.
  private(set) lazy var workspace = AppModel()

  func application(
    _ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    // Set before launching ends, so a notice that launched the app is delivered here.
    UNUserNotificationCenter.current().delegate = self
    return true
  }

  func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    Task { await workspace.registerPushDevice(token) }
  }

  func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
    Log.background.failure("Registering for push notifications", error)
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    let userInfo = notification.request.content.userInfo
    guard Self.isAmateNotice(userInfo) else { return [] }
    return await presentation(threadRef: userInfo["threadRef"] as? String)
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
  ) async {
    guard let sessionID = response.notification.request.content.userInfo["sessionId"] as? String
    else { return }
    await workspace.openNotified(sessionID)
  }

  /// AMATE's reply notices carry the conversation; any other notice is not shown.
  nonisolated static func isAmateNotice(_ userInfo: [AnyHashable: Any]) -> Bool {
    userInfo["sessionId"] is String || userInfo["threadRef"] is String
  }

  /// AMATE's reply notices, as upstream shows them: not for the conversation already open.
  private func presentation(threadRef: String?) -> UNNotificationPresentationOptions {
    Self.presentation(threadRef: threadRef, openThread: workspace.openThread)
  }

  nonisolated static func presentation(threadRef: String?, openThread: String?)
    -> UNNotificationPresentationOptions
  {
    threadRef != nil && threadRef == openThread ? [] : [.banner, .list, .sound]
  }
}
