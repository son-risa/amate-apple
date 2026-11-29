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
        Text("Signed in.")
        Button("Sign out", role: .destructive) { model.signOut() }
      }
      if let message = model.message {
        Text(message).foregroundStyle(.red).multilineTextAlignment(.center)
      }
    }
    .padding()
  }
}
