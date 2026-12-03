import AmateCore
import FirebaseCore
import FirebaseMessaging
import UIKit
import UserNotifications

/// The app's only delegate for notices, for both tabs. Gets the device an FCM token for rust-idp's
/// notices of new requests and hands the APNs token to AMATE for its reply notices; a tapped notice
/// opens its request or its conversation. Firebase is used for Messaging only; the app links no Analytics.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
  let model = ApprovalModel()
  /// The AMATE tab's model. Lazy because AppModel reads the keychain once when made, and in UI tests
  /// AmateApp saves the session there first.
  private(set) lazy var workspace = AppModel()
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

  // Both tabs ask for notices, and either may register: AMATE sends to the APNs token itself.
  func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    Task { await workspace.registerPushDevice(token) }
    // Info.plist turns off Firebase's swizzling, so the APNs token is handed over here.
    guard configured else { return }
    Messaging.messaging().apnsToken = deviceToken
    // The AMATE tab may register while Approvals is signed out; enable() registers again on sign-in.
    guard model.phase == .signedIn else { return }
    // Auto-init is off (Info.plist), so the first token is asked for; FCM's later changes come
    // through the delegate.
    Messaging.messaging().token { token, _ in
      guard let token else { return }
      Task { @MainActor in await self.model.pushTokenReceived(token) }
    }
  }

  func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
    Log.background.failure("Registering for push notifications", error)
  }

  nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
    guard let fcmToken else { return }
    Task { @MainActor in await self.model.pushTokenReceived(fcmToken) }
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    let userInfo = notification.request.content.userInfo
    if PushMessage.requestID(from: userInfo) != nil {
      guard await model.phase == .signedIn else { return [] }
      Task { @MainActor in await self.model.loadApprovals() }
      return [.banner, .list, .sound]
    }
    guard Self.isAmateNotice(userInfo) else { return [] }
    return await presentation(threadRef: userInfo["threadRef"] as? String)
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
  ) async {
    let userInfo = response.notification.request.content.userInfo
    if let id = PushMessage.requestID(from: userInfo) {
      await model.open(requestID: id)
    } else if let sessionID = userInfo["sessionId"] as? String {
      await openConversation(sessionID)
    }
  }

  /// AMATE's reply notices carry the conversation; any other notice is not shown.
  private nonisolated static func isAmateNotice(_ userInfo: [AnyHashable: Any]) -> Bool {
    userInfo["sessionId"] is String || userInfo["threadRef"] is String
  }

  /// AMATE's reply notices, as upstream shows them: not for the conversation already open.
  private func presentation(threadRef: String?) -> UNNotificationPresentationOptions {
    threadRef != nil && threadRef == workspace.openThread ? [] : [.banner, .list, .sound]
  }

  private func openConversation(_ sessionID: String) async {
    model.tab = .workspace
    await workspace.openNotified(sessionID)
  }
}
