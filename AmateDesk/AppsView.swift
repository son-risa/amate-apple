import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The list of apps AMATE may read. Only this window changes it.
struct AppsView: View {
  let model: DeskModel
  @State private var refusal: String?
  @State private var warning: AppList.Entry?

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("AMATE may read only these apps, and only to look, scroll and select.")
      List {
        ForEach(model.settings.apps.entries, id: \.bundleID) { entry in
          HStack {
            VStack(alignment: .leading) {
              Text(verbatim: entry.name)
              Text(verbatim: entry.path).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Remove from List") { Task { await model.remove(bundleID: entry.bundleID) } }
          }
        }
      }
      .frame(minHeight: 160)
      HStack {
        Button("Add App…") { choose() }
        Spacer()
        if model.isPaused {
          Button("Resume") { Task { await model.resume() } }
        }
      }
      if let refusal = refusal ?? model.saveFailure {
        Text(verbatim: refusal).foregroundStyle(.red)
      }
    }
    .padding(16)
    .frame(width: 460)
    .alert(
      "Browsers, mail and messages can carry instructions and can send things out.", isPresented: warningShown,
      presenting: warning
    ) { entry in
      Button("Add \(entry.name) Anyway") { Task { await model.add(entry) } }
      Button("Don't Add", role: .cancel) {}
    }
  }

  private var warningShown: Binding<Bool> {
    Binding(get: { warning != nil }, set: { if !$0 { warning = nil } })
  }

  private func choose() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.application]
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    panel.canChooseDirectories = false
    guard panel.runModal() == .OK, let url = panel.url else { return }
    refusal = nil
    switch DeskModel.choice(forAppAt: url) {
    case .add(let entry): Task { await model.add(entry) }
    case .warn(let entry): warning = entry
    case .refuse(let message): refusal = message
    }
  }
}
