import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct QuickAskView: View {
  @Bindable var quickAsk: QuickAsk
  let close: () -> Void
  let openInBrowser: () -> Void
  let addScreen: () -> Void
  @FocusState private var fieldFocused: Bool
  @State private var copied = false
  @State private var hideCopied: Task<Void, Never>?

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
        Button(action: addScreen) {
          Label("Add Picture of a Window or Screen", systemImage: "macwindow.badge.plus")
        }
        .labelStyle(.iconOnly)
        .help("Add Picture of a Window or Screen")
        .disabled(!quickAsk.canAttachMore)
        if quickAsk.phase == .streaming {
          Button("Stop Reply") { Task { await quickAsk.stop() } }
        } else {
          Button("Send Request", action: submit)
            .disabled(!quickAsk.canSend)
        }
      }
      if !quickAsk.attachments.isEmpty || quickAsk.selection != nil || quickAsk.preparingImages > 0 {
        attached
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
          copyButtons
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
    .onDrop(of: [.image, .fileURL], isTargeted: nil) { Self.drop($0, into: quickAsk) }
    .onAppear { fieldFocused = true }
    .onChange(of: quickAsk.focusRequest) { fieldFocused = true }
    .onChange(of: quickAsk.finishedReply) {
      hideCopied?.cancel()
      copied = false
    }
  }

  /// What goes with the next request, each with a button to take it off.
  private var attached: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        if let selection = quickAsk.selection {
          chip(systemImage: "text.quote", remove: { quickAsk.removeSelection() }) {
            if selection.shortened {
              Text("Selected text, first \(selection.text.count) of \(selection.originalCount) characters")
            } else {
              Text("Selected text, \(selection.text.count) characters")
            }
          }
        }
        ForEach(quickAsk.attachments) { attachment in
          chip(systemImage: "photo", remove: { quickAsk.remove(attachment) }) {
            Text(verbatim: attachment.name)
          }
        }
        if quickAsk.preparingImages > 0 {
          ProgressView().controlSize(.small)
        }
      }
    }
    .font(.callout)
  }

  private func chip<Content: View>(
    systemImage: String, remove: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Content
  ) -> some View {
    HStack(spacing: 4) {
      Image(systemName: systemImage).foregroundStyle(.secondary)
      label().lineLimit(1)
      Button(action: remove) {
        Image(systemName: "xmark.circle.fill")
      }
      .buttonStyle(.plain)
      .foregroundStyle(.secondary)
      .accessibilityLabel(Text("Remove from Request"))
    }
    .padding(.horizontal, 8)
    .padding(.vertical, 4)
    .background(.quaternary, in: Capsule())
  }

  /// Images dropped from Finder or another app. Each arrives as a file that is gone once the
  /// handler returns, so it is read there, off the main thread.
  static func drop(_ providers: [NSItemProvider], into quickAsk: QuickAsk) -> Bool {
    let images = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }
    guard !images.isEmpty else {
      quickAsk.refuse(AttachRefusal(message: String(localized: "Only images can be attached.")))
      return false
    }
    for provider in images {
      let name = provider.suggestedName ?? "image"
      _ = provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
        let read = url.map { ImageShrink.readFile($0) } ?? .failure(.unreadable)
        Task { @MainActor in
          switch read {
          case .success(let data): await quickAsk.attachImage(data, name: name)
          case .failure(let refusal): quickAsk.refuse(refusal)
          }
        }
      }
    }
    return true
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

  /// Shown once the reply has stopped coming. Shift-Command-C leaves Command-C to the field.
  @ViewBuilder private var copyButtons: some View {
    if let text = quickAsk.finishedReply {
      if copied {
        Text("Copied to Clipboard").foregroundStyle(.secondary)
      }
      Button("Copy") { copy(Self.plainText(text)) }
        .keyboardShortcut("c", modifiers: [.command, .shift])
        .help("Copy the reply (⇧⌘C)")
      if let table = ReplyTable.tsv(text) {
        Button("Copy as Table") { copy(table) }
          .help("Copy only the tables, with tabs between cells, to paste into a spreadsheet")
      }
    }
  }

  private func copy(_ text: String) {
    Self.write(text, to: .general)
    copied = true
    hideCopied?.cancel()
    hideCopied = Task {
      try? await Task.sleep(for: .seconds(2))
      if !Task.isCancelled { copied = false }
    }
  }

  /// The reply's text as the panel shows it, without the Markdown marks.
  static func plainText(_ text: String) -> String {
    markdown(text).map { String($0.characters) } ?? text
  }

  static func write(_ text: String, to pasteboard: NSPasteboard) {
    pasteboard.clearContents()
    pasteboard.setString(text, forType: .string)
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
