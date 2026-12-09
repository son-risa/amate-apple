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
  private var desk: DeskLinkClient { delegate.desk }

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
    Text(deskLine)
    Button("Check AMATE Desk") { Task { await desk.refresh() } }
    if case .ready = desk.state {
      // AMATE Desk pauses after a stop until the person resumes it there.
      Button("Stop AMATE Desk Reading") {
        Task {
          _ = await DeskLinkClient.stop(team: DeskLink.team)
          await desk.refresh()
        }
      }
    }
    Divider()
    Button("Quit AMATE") { NSApplication.shared.terminate(nil) }
      .keyboardShortcut("q")
  }

  /// AMATE Desk reads other apps' screens for AMATE; it is installed separately.
  private var deskLine: LocalizedStringKey {
    switch desk.state {
    case .unchecked: "AMATE Desk: not checked"
    case .unreachable: "AMATE Desk: not running"
    case .needsSetup: "AMATE Desk: needs setting up"
    case .ready: "AMATE Desk: ready"
    }
  }

  private var shortcut: Binding<HotKey.Choice> {
    Binding(get: { delegate.hotKey.choice }, set: { delegate.hotKey.select($0) })
  }
}
