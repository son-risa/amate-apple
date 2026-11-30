import SwiftUI

@main
struct AmateApp: App {
  @State private var model = AppModel()

  var body: some Scene {
    WindowGroup {
      ContentView(model: model)
    }
  }
}

struct ContentView: View {
  let model: AppModel

  var body: some View {
    VStack(spacing: 24) {
      Text("amate").font(.largeTitle.bold())
      switch model.phase {
      case .notConfigured:
        Text("This build has no sign-in server configured.")
          .multilineTextAlignment(.center)
      case .signedOut, .signingIn:
        Text("Sign in to approve sign-in requests.")
          .multilineTextAlignment(.center)
        Button {
          Task { await model.signIn() }
        } label: {
          if model.phase == .signingIn {
            ProgressView()
          } else {
            Text("Sign in")
          }
        }
        .buttonStyle(.borderedProminent)
        .disabled(model.phase == .signingIn)
      case .signedIn:
        ApprovalsView(model: model)
        Button("Sign out", role: .destructive) { model.signOut() }
      }
      if let message = model.message {
        Text(message).foregroundStyle(.red).multilineTextAlignment(.center)
      }
    }
    .padding()
  }
}

struct ApprovalsView: View {
  let model: AppModel

  var body: some View {
    List {
      if model.approvals.isEmpty {
        Text("No requests are waiting.").foregroundStyle(.secondary)
      }
      ForEach(model.approvals) { item in
        VStack(alignment: .leading, spacing: 8) {
          Text(item.bindingMessage.isEmpty ? "(no message)" : item.bindingMessage).font(.headline)
          Text("From \(item.clientID)").font(.caption).foregroundStyle(.secondary)
          HStack {
            Button("Approve") { Task { await model.approve(item) } }
              .buttonStyle(.borderedProminent)
            Button("Reject", role: .destructive) { Task { await model.reject(item) } }
              .buttonStyle(.bordered)
            if model.answering == item.id { ProgressView() }
          }
          .disabled(model.answering != nil)
        }
        .padding(.vertical, 4)
      }
    }
    .refreshable { await model.loadApprovals() }
    // No push yet, so the list is polled while it is on screen.
    .task {
      while !Task.isCancelled {
        await model.loadApprovals()
        try? await Task.sleep(for: .seconds(5))
      }
    }
  }
}
