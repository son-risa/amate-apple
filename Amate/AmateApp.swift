import AmateCore
import SwiftUI

@main
struct AmateApp: App {
  @State private var model = ApprovalModel()
  @State private var workspace: AppModel

  init() {
    #if DEBUG
      Self.saveUITestSession()
    #endif
    // Made here, after the UI test session is saved: AppModel reads the keychain once.
    _workspace = State(initialValue: AppModel())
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
      TabView {
        Tab("Approvals", systemImage: "checkmark.shield") {
          ContentView(model: model)
        }
        // qm's client, signed in to the AMATE portal on its own (its session is separate from rust-idp's tokens).
        Tab("AMATE", systemImage: "bubble.left.and.text.bubble.right") {
          RootView(model: workspace).tint(QMTheme.ink)
        }
      }
    }
  }
}

struct ContentView: View {
  let model: ApprovalModel

  var body: some View {
    if model.phase == .signedIn {
      NavigationStack {
        ApprovalsView(model: model)
      }
    } else {
      LoginView(model: model)
    }
  }
}

struct LoginView: View {
  let model: ApprovalModel

  var body: some View {
    VStack(spacing: 24) {
      Text("amate").font(.largeTitle.bold())
      if model.phase == .notConfigured {
        Text("This build has no login server configured.")
          .multilineTextAlignment(.center)
      } else {
        Button {
          Task { await model.signIn() }
        } label: {
          if model.phase == .signingIn {
            ProgressView()
          } else {
            Text("Continue with a passkey")
          }
        }
        .buttonStyle(.borderedProminent)
        .disabled(model.phase == .signingIn)
      }
      if let message = model.message {
        Text(message).foregroundStyle(.red).multilineTextAlignment(.center)
      }
    }
    .padding()
  }
}

/// A request opened from the list, with the deadline it had then: the list may drop it meanwhile.
struct OpenedRequest: Hashable {
  let item: PendingApproval
  let deadline: Date?
}

struct ApprovalsView: View {
  let model: ApprovalModel
  @Environment(\.scenePhase) private var scenePhase

  var body: some View {
    List {
      if let message = model.message {
        Text(message).foregroundStyle(.red)
      }
      if let listError = model.listError {
        Text(listError).foregroundStyle(.red)
      } else if !model.listLoaded {
        ProgressView().frame(maxWidth: .infinity)
      }
      if model.listLoaded, model.approvals.isEmpty {
        VStack(alignment: .leading, spacing: 4) {
          Text("No requests are waiting.")
          Text("Requests arrive here while amate is open.").font(.caption)
        }
        .foregroundStyle(.secondary)
      }
      ForEach(model.approvals) { item in
        NavigationLink(value: OpenedRequest(item: item, deadline: model.deadlines[item.id])) {
          RequestRow(item: item, deadline: model.deadlines[item.id])
        }
      }
    }
    .navigationTitle("Approval requests")
    .navigationDestination(for: OpenedRequest.self) { opened in
      ApprovalDetailView(model: model, opened: opened)
    }
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        // Logging in again with a passkey undoes it, so there is no confirmation.
        Button("Log out") { model.signOut() }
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
    .onChange(of: scenePhase) { _, phase in
      if phase == .active {
        Task { await model.loadApprovals() }
      }
    }
  }
}

struct RequestRow: View {
  let item: PendingApproval
  let deadline: Date?

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Request from \(item.clientID)").font(.headline)
      if !item.bindingMessage.isEmpty {
        Text("Code: \(item.bindingMessage)").font(.subheadline)
      }
      if let deadline {
        TimeLeft(deadline: deadline).font(.caption).foregroundStyle(.secondary)
      }
    }
    .padding(.vertical, 4)
  }
}

struct TimeLeft: View {
  let deadline: Date

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1)) { context in
      let left = Int(deadline.timeIntervalSince(context.date).rounded(.up))
      if left > 0 {
        Text("Time left: \(Duration.seconds(left).formatted(.time(pattern: .minuteSecond)))")
      } else {
        Text("Expired")
      }
    }
  }
}

/// Approving happens only here, not in the list, so the code is in front of the person when they decide.
struct ApprovalDetailView: View {
  let model: ApprovalModel
  let opened: OpenedRequest
  @Environment(\.dismiss) private var dismiss
  @State private var result: LocalizedStringResource?
  /// The server answered that the request is no longer waiting (expired or already handled).
  @State private var gone = false

  private var item: PendingApproval { opened.item }

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1)) { context in
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text("Request from \(item.clientID)").font(.title2.bold())
          VStack(alignment: .leading, spacing: 8) {
            Text("Confirmation code").font(.caption).foregroundStyle(.secondary)
            if item.bindingMessage.isEmpty {
              Text("(no code)").font(.title.bold())
            } else {
              Text(item.bindingMessage).font(.title.monospaced().bold())
            }
          }
          .padding()
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))
          Text(
            "Approve only if you started this yourself just now, on a computer or another device, and it shows the same code. If you did not, reject it."
          )
          if let result {
            Text(result).font(.headline)
            Button("Back to requests") { dismiss() }
              .buttonStyle(.bordered)
          } else if gone {
            Text("This request can no longer be answered.").font(.headline)
            Button("Back to requests") { dismiss() }
              .buttonStyle(.bordered)
          } else if let deadline = opened.deadline, deadline <= context.date {
            Text("This request has expired. Start again on the device that asked.").font(.headline)
            Button("Back to requests") { dismiss() }
              .buttonStyle(.bordered)
          } else {
            if let deadline = opened.deadline {
              TimeLeft(deadline: deadline).foregroundStyle(.secondary)
            }
            answerButtons
          }
          if let message = model.message {
            Text(message).foregroundStyle(.red)
          }
        }
        .padding()
      }
    }
    .navigationTitle("Request")
    .navigationBarTitleDisplayMode(.inline)
  }

  private var answerButtons: some View {
    VStack(spacing: 12) {
      Button {
        Task {
          settle(await model.approve(item), done: "Approved. The device that asked will go on.")
        }
      } label: {
        Text("Approve").frame(maxWidth: .infinity)
      }
      .buttonStyle(.borderedProminent)
      Button(role: .destructive) {
        Task {
          settle(await model.reject(item), done: "Rejected. The device that asked will not go on.")
        }
      } label: {
        Text("Reject").frame(maxWidth: .infinity)
      }
      .buttonStyle(.bordered)
      if model.answering == item.id { ProgressView() }
    }
    .controlSize(.large)
    .disabled(model.answering != nil)
  }

  private func settle(_ answer: ApprovalModel.Answer, done: LocalizedStringResource) {
    switch answer {
    case .done: result = done
    case .gone: gone = true
    case .notDone: break
    }
  }
}
