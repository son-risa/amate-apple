import AmateCore
import FirebaseCore
import FirebaseMessaging
import UIKit
import UserNotifications

/// Gets the device an FCM token for rust-idp's notices of new requests, and opens a request when its
/// notice is tapped. Firebase is used for Messaging only; the app links no Analytics.
@MainActor
final class PushNotifications: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
  let model = ApprovalModel()
  /// False in builds without GoogleService-Info.plist, such as local ones: they run without notices.
  private var configured = false

  func application(
    _ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    // Set before launching ends, so a notice that launched the app is delivered here.
    UNUserNotificationCenter.current().delegate = self
    if Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil {
      FirebaseApp.configure()
      Messaging.messaging().delegate = self
      // The next sign-in gets a new token through enable().
      model.onSignOut = { Messaging.messaging().deleteToken { _ in } }
      configured = true
    }
    return true
  }

  /// Asks to show notices and, if allowed, registers with APNs. Without permission the list still
  /// works; it is only not announced.
  func enable() async {
    guard configured,
      (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true
    else { return }
    UIApplication.shared.registerForRemoteNotifications()
  }

  // Info.plist turns off Firebase's swizzling, so the APNs token is handed over here.
  func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    guard configured else { return }
    Messaging.messaging().apnsToken = deviceToken
    // Auto-init is off (Info.plist), so the first token is asked for; FCM's later changes come
    // through the delegate.
    Messaging.messaging().token { token, _ in
      guard let token else { return }
      Task { @MainActor in await self.model.pushTokenReceived(token) }
    }
  }

  nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
    guard let fcmToken else { return }
    Task { @MainActor in await self.model.pushTokenReceived(fcmToken) }
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    guard PushMessage.requestID(from: notification.request.content.userInfo) != nil,
      await model.phase == .signedIn
    else { return [] }
    Task { @MainActor in await self.model.loadApprovals() }
    return [.banner, .list, .sound]
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
  ) async {
    guard let id = PushMessage.requestID(from: response.notification.request.content.userInfo) else { return }
    await model.open(requestID: id)
  }
}
