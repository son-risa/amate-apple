import SwiftUI

@main
struct AmateMacApp: App {
  @NSApplicationDelegateAdaptor(MacAppDelegate.self) private var delegate

  var body: some Scene {
    MenuBarExtra("AMATE", systemImage: "bubble.left.and.bubble.right") {
      AccountMenu(account: delegate.account, delegate: delegate)
    }
    .menuBarExtraStyle(.menu)
  }
}

private struct AccountMenu: View {
  let account: MacAccount
  let delegate: MacAppDelegate

  var body: some View {
    switch account.status {
    case .signedOut:
      Text("Not signed in")
      Button("Sign In to AMATE…") { account.signIn() }
    case .signingIn:
      Text("Signing in…")
      Button("Cancel Sign-In") { account.cancelSignIn() }
    case .signedIn(let name):
      if let name { Text(verbatim: name) } else { Text("Signed in") }
      Button("Sign Out of AMATE") { account.signOut() }
      Divider()
      Button("Ask AMATE… (\(delegate.hotKey.choice.label))") { delegate.ask() }
      Picker("Shortcut to Ask", selection: shortcut) {
        ForEach(HotKey.Choice.allCases) { Text(verbatim: $0.label).tag($0) }
      }
      if let failure = delegate.hotKey.failure {
        Text(verbatim: failure)
      }
    }
    if let failure = account.failure {
      Text(verbatim: failure)
    }
    Divider()
    Button("Quit AMATE") { NSApplication.shared.terminate(nil) }
      .keyboardShortcut("q")
  }

  private var shortcut: Binding<HotKey.Choice> {
    Binding(get: { delegate.hotKey.choice }, set: { delegate.hotKey.select($0) })
  }
}
