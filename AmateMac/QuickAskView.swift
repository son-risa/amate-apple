import SwiftUI

struct QuickAskView: View {
  @Bindable var quickAsk: QuickAsk
  let close: () -> Void
  let openInBrowser: () -> Void
  @FocusState private var fieldFocused: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .firstTextBaseline, spacing: 10) {
        Image(systemName: "bubble.left.and.bubble.right")
          .foregroundStyle(.secondary)
        TextField("Ask AMATE anything", text: $quickAsk.draft, axis: .vertical)
          .textFieldStyle(.plain)
          .font(.title3)
          .lineLimit(1...6)
          .focused($fieldFocused)
          .onSubmit(submit)
        if quickAsk.phase == .streaming {
          Button("Stop Reply") { Task { await quickAsk.stop() } }
        } else {
          Button("Send Request", action: submit)
            .disabled(!quickAsk.canSend)
        }
      }
      if !quickAsk.asked.isEmpty || quickAsk.failure != nil {
        Divider()
        if !quickAsk.asked.isEmpty {
          ScrollView {
            VStack(alignment: .leading, spacing: 8) {
              ForEach(Array(quickAsk.asked.enumerated()), id: \.offset) { _, text in
                Text(verbatim: text).foregroundStyle(.secondary)
              }
              replyText
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
          }
          .frame(maxHeight: 360)
          .fixedSize(horizontal: false, vertical: true)
        }
        if let failure = quickAsk.failure {
          Text(verbatim: failure).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
        }
        HStack {
          status
          Spacer()
          if quickAsk.thread != nil {
            Button("Open in Browser", action: openInBrowser)
          }
        }
        .font(.callout)
      }
    }
    .padding(16)
    .frame(width: 600)
    .onExitCommand(perform: close)
    .onAppear { fieldFocused = true }
    .onChange(of: quickAsk.focusRequest) { fieldFocused = true }
  }

  @ViewBuilder private var replyText: some View {
    let text = quickAsk.reply.text
    if !text.isEmpty {
      if let styled = Self.markdown(text) {
        Text(styled)
      } else {
        Text(verbatim: text)
      }
    }
  }

  @ViewBuilder private var status: some View {
    switch quickAsk.reply.end {
    case .needsApproval:
      Text("This needs your approval. Open in Browser to answer.").foregroundStyle(.orange)
    case .stopped:
      Text("Reply stopped.").foregroundStyle(.secondary)
    case .failed(let reason):
      Text(verbatim: reason).foregroundStyle(.red)
    case .replied, nil:
      switch quickAsk.phase {
      case .sending: Text("Sending your request…").foregroundStyle(.secondary)
      case .streaming: Text("AMATE is replying…").foregroundStyle(.secondary)
      case .idle, .ended: EmptyView()
      }
    }
  }

  /// The reply's inline Markdown, keeping only https links.
  static func markdown(_ text: String) -> AttributedString? {
    guard
      var styled = try? AttributedString(
        markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))
    else { return nil }
    let unsafe = styled.runs.compactMap { run in
      run.link.map { $0.scheme?.lowercased() == "https" } == false ? run.range : nil
    }
    for range in unsafe { styled[range].link = nil }
    return styled
  }

  private func submit() {
    Task { await quickAsk.send() }
  }
}
