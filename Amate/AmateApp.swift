import SwiftUI

@main
struct AmateApp: App {
  /// Holds the AMATE model, so a tapped notice reaches it even when it launched the app.
  @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate

  init() {
    #if DEBUG
      // Before the body first reads delegate.workspace: AppModel reads the keychain once.
      Self.saveUITestSession()
    #endif
  }

  #if DEBUG
    /// The UI tests start signed in to a fake workspace, launched with
    /// `-workspaceOrigin http://localhost:<port> -AmateUITestSession <token>`.
    /// The token is only sent back as the portal cookie; the app never inspects it.
    private static func saveUITestSession() {
      let defaults = UserDefaults.standard
      guard let token = defaults.string(forKey: "AmateUITestSession"),
        let origin = defaults.string(forKey: "workspaceOrigin"),
        let url = AppModel.workspaceURL(origin)
      else { return }
      try? SessionVault(account: url.absoluteString).write(token)
    }
  #endif

  var body: some Scene {
    WindowGroup {
      RootView(model: delegate.workspace).tint(QMTheme.ink)
    }
  }
}
