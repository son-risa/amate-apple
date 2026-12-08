import SwiftUI

@main
struct AmateMacApp: App {
  @State private var account: MacAccount

  init() {
    let account = MacAccount.configured()
    _account = State(initialValue: account)
    // As the unit tests' host, the app stays offline whatever the keychain holds.
    if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
      Task { await account.restore() }
    }
  }

  var body: some Scene {
    MenuBarExtra("AMATE", systemImage: "bubble.left.and.bubble.right") {
      AccountMenu(account: account)
    }
    .menuBarExtraStyle(.menu)
  }
}

private struct AccountMenu: View {
  let account: MacAccount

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
    }
    if let failure = account.failure {
      Text(verbatim: failure)
    }
    Divider()
    Button("Quit AMATE") { NSApplication.shared.terminate(nil) }
      .keyboardShortcut("q")
  }
}
