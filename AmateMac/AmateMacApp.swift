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

struct AccountMenu: View {
  /// One line of the menu, so the tests can read what it holds for each status.
  enum Item: Equatable {
    case notSignedIn
    case signIn
    case signingIn
    case cancelSignIn
    case name(String?)
    case signOut
    case ask
    case shortcut
    case shortcutFailure
    case accountFailure
    case desk
    case deskChecked
    case deskJournal
    case checkDesk
    case stopDesk
    case quit
    case divider
  }

  let account: MacAccount
  let delegate: MacAppDelegate
  private var desk: DeskLinkClient { delegate.desk }

  static func items(for status: MacAccount.Status) -> [Item] {
    let top: [Item] =
      switch status {
      case .signedOut: [.notSignedIn, .signIn]
      case .signingIn: [.signingIn, .cancelSignIn]
      case .signedIn(let name): [.name(name), .signOut, .divider, .ask, .shortcut, .shortcutFailure]
      }
    return top + [.accountFailure, .divider, .desk, .deskChecked, .deskJournal, .checkDesk, .stopDesk, .divider, .quit]
  }

  var body: some View {
    ForEach(Array(Self.items(for: account.status).enumerated()), id: \.offset) { _, item in
      line(item)
    }
  }

  @ViewBuilder
  private func line(_ item: Item) -> some View {
    switch item {
    case .notSignedIn: Text("Not signed in")
    case .signIn: Button("Sign In to AMATE…") { account.signIn() }
    case .signingIn: Text("Signing in…")
    case .cancelSignIn: Button("Cancel Sign-In") { account.cancelSignIn() }
    case .name(let name?): Text(verbatim: name)
    case .name(nil): Text("Signed in")
    case .signOut: Button("Sign Out of AMATE") { account.signOut() }
    case .ask: Button("Ask AMATE… (\(delegate.hotKey.choice.label))") { delegate.ask() }
    case .shortcut:
      Picker("Shortcut to Ask", selection: shortcut) {
        ForEach(HotKey.Choice.allCases) { Text(verbatim: $0.label).tag($0) }
      }
    case .shortcutFailure:
      if let failure = delegate.hotKey.failure { Text(verbatim: failure) }
    case .accountFailure:
      if let failure = account.failure { Text(verbatim: failure) }
    case .desk: Text(deskLine)
    case .deskChecked:
      if !desk.isChecking, let checked = desk.lastChecked {
        Text("Checked at \(checked.formatted(date: .omitted, time: .standard))")
      }
    case .deskJournal:
      if let failure = delegate.deskJournalFailure { Text(verbatim: failure) }
    case .checkDesk:
      if desk.isChecking {
        Text("Checking AMATE Desk…")
      } else {
        Button("Check AMATE Desk") { Task { await desk.refresh() } }
      }
    case .stopDesk:
      if case .ready = desk.state {
        // AMATE Desk pauses after a stop until the person resumes it there.
        Button("Stop AMATE Desk Reading") {
          Task {
            _ = await DeskLinkClient.stop(team: DeskLink.team)
            await desk.refresh()
          }
        }
      }
    case .quit:
      Button("Quit AMATE") { NSApplication.shared.terminate(nil) }
        .keyboardShortcut("q")
    case .divider: Divider()
    }
  }

  /// AMATE Desk reads other apps' screens for AMATE; it is installed separately.
  private var deskLine: LocalizedStringKey {
    switch desk.state {
    case .unchecked: "AMATE Desk: not checked"
    case .notInstalled: "AMATE Desk: not installed"
    case .unreachable: "AMATE Desk: installed, not answering"
    case .needsSetup: "AMATE Desk: needs setting up"
    case .ready: "AMATE Desk: ready"
    }
  }

  private var shortcut: Binding<HotKey.Choice> {
    Binding(get: { delegate.hotKey.choice }, set: { delegate.hotKey.select($0) })
  }
}
