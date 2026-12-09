import AppKit
import SwiftUI

/// The one welcome window, made on first use and brought forward again after that.
@MainActor
final class WelcomeWindow {
  private let account: MacAccount
  private var window: NSWindow?

  init(account: MacAccount) {
    self.account = account
  }

  func show() {
    let window = self.window ?? makeWindow()
    self.window = window
    // A menu bar app is not active, so the window would open behind other apps.
    NSApplication.shared.activate()
    window.makeKeyAndOrderFront(nil)
  }

  private func makeWindow() -> NSWindow {
    let window = NSWindow(contentViewController: NSHostingController(rootView: WelcomeView(account: account) {
      [weak self] in self?.window?.close()
    }))
    window.title = "AMATE"
    window.styleMask = [.titled, .closable]
    window.isReleasedWhenClosed = false
    window.center()
    return window
  }
}

struct WelcomeView: View {
  let account: MacAccount
  let close: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Label {
        Text("AMATE is in the menu bar")
      } icon: {
        Image(systemName: "bubble.left.and.bubble.right")
      }
      .font(.headline)
      Text("Click its icon at the top right of the screen to sign in or out. When the menu bar is full, the icon can be hidden behind the camera housing.")
        .fixedSize(horizontal: false, vertical: true)
      switch account.status {
      case .signedOut:
        Text("Not signed in").foregroundStyle(.secondary)
      case .signingIn:
        Text("Signing in…").foregroundStyle(.secondary)
      case .signedIn(let name):
        if let name { Text(verbatim: name).foregroundStyle(.secondary) } else { Text("Signed in").foregroundStyle(.secondary) }
      }
      if let failure = account.failure {
        Text(verbatim: failure).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
      }
      HStack {
        Spacer()
        Button("Close Window", action: close)
        if account.status == .signedOut {
          Button("Sign In to AMATE…") { account.signIn() }
            .keyboardShortcut(.defaultAction)
        }
      }
    }
    .padding(20)
    .frame(width: 360)
  }
}
