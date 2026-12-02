import AmateCore
import SwiftUI

@main
struct AmateApp: App {
  /// Holds the approvals model, so a tapped notice reaches it even when it launched the app.
  @UIApplicationDelegateAdaptor(PushNotifications.self) private var push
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
      TabView(selection: Bindable(push.model).tab) {
        Tab("Approvals", systemImage: "checkmark.shield", value: AppTab.approvals) {
          ContentView(model: push.model)
            // Asked once signed in, so the prompt comes when the notices mean something.
            .task(id: push.model.phase == .signedIn) {
              if push.model.phase == .signedIn { await push.enable() }
            }
        }
        // qm's client, signed in to the AMATE portal on its own (its session is separate from rust-idp's tokens).
        Tab("AMATE", systemImage: "bubble.left.and.text.bubble.right", value: AppTab.workspace) {
          RootView(model: workspace).tint(QMTheme.ink)
        }
      }
    }
  }
}

struct ContentView: View {
  @Bindable var model: ApprovalModel

  var body: some View {
    if model.phase == .signedIn {
      NavigationStack(path: $model.path) {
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
    // Polled while on screen as well: notices may be off, and FCM does not promise delivery.
    .task {
      while !Task.isCancelled {
        await model.loadApprovals()
        try? await Task.sleep(for: .seconds(5))
      }
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active {
        Task { await model.loadApprovals() }
        Task { await model.registerDevice() }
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
          if let details = item.authorizationDetails {
            AuthorizationDetailsView(details: details)
          } else if item.authorizationDetailsUnreadable {
            Text("Part of what this request asks for cannot be shown in this app.")
              .foregroundStyle(.secondary)
          }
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

/// The client's own words for what it asks, shown as they come: the app does not know each type.
struct AuthorizationDetailsView: View {
  let details: [AuthorizationDetail]

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("What is requested").font(.caption).foregroundStyle(.secondary)
      ForEach(Array(details.enumerated()), id: \.offset) { _, detail in
        VStack(alignment: .leading, spacing: 6) {
          Text(verbatim: detail.type).font(.headline.monospaced())
          // By position: names cut short to the same text would share an id.
          ForEach(Array(detail.fields.enumerated()), id: \.offset) { _, field in
            VStack(alignment: .leading, spacing: 2) {
              Text(verbatim: field.name).font(.caption.monospaced()).foregroundStyle(.secondary)
              Text(verbatim: field.value).font(.body.monospaced()).textSelection(.enabled)
              if field.shortened {
                Text("Shortened.").font(.caption).foregroundStyle(.secondary)
              }
            }
          }
          if detail.omittedFields > 0 {
            Text("\(detail.omittedFields) more fields are not shown.").font(.caption).foregroundStyle(.secondary)
          }
        }
      }
    }
    .padding()
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))
  }
}
