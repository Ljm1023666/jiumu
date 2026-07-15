import SwiftUI

struct ChatDetailView: View {
    let thread: ChatThread
    @Environment(AppSession.self) private var session
    @State private var draft = ""
    @State private var showAttach = false
    @State private var bubbles: [ChatBubbleKind] = []
    @State private var isLoading = false
    @State private var isSending = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            if let title = thread.relatedDemandTitle {
                contextBanner(title: title)
            }
            messageList
            composer
        }
        .background(AppTheme.groupedBackground.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(thread.peer.name)
                    .font(.headline)
            }
        }
        .task { await loadMessages() }
        .alert("发送失败", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func contextBanner(title: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            if let remaining = thread.remainingCommText {
                Label("沟通剩余 \(remaining)", systemImage: "timer")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.primary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surface)
        .overlay(alignment: .bottom) { Divider() }
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    if isLoading && bubbles.isEmpty {
                        ProgressView().padding(.top, 40)
                    }
                    ForEach(Array(bubbles.enumerated()), id: \.offset) { index, bubble in
                        bubbleView(bubble)
                            .id(index)
                    }
                }
                .padding(16)
            }
            .onChange(of: bubbles.count) { _, _ in
                if let last = bubbles.indices.last {
                    withAnimation { proxy.scrollTo(last, anchor: .bottom) }
                }
            }
        }
    }

    @ViewBuilder
    private func bubbleView(_ bubble: ChatBubbleKind) -> some View {
        switch bubble {
        case .system(let text):
            Text(text)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryLabel)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(uiColor: .tertiarySystemFill).opacity(0.7))
                .clipShape(Capsule())
                .frame(maxWidth: .infinity)

        case .time(let text):
            Text(text)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryLabel)
                .frame(maxWidth: .infinity)

        case .text(let text, let isMine):
            HStack(alignment: .bottom, spacing: 8) {
                if isMine { Spacer(minLength: 48) }
                if !isMine {
                    Circle()
                        .fill(AppTheme.primary.opacity(0.15))
                        .frame(width: 32, height: 32)
                        .overlay {
                            Text(String(thread.peer.name.prefix(1)))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.primary)
                        }
                }
                Text(text)
                    .font(.body)
                    .foregroundStyle(isMine ? .white : AppTheme.onSurface)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(isMine ? AppTheme.primary : AppTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                if !isMine { Spacer(minLength: 48) }
            }

        case .demandCard:
            EmptyView()
        }
    }

    private var composer: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    withAnimation { showAttach.toggle() }
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 32, height: 32)
                        .background(Color(uiColor: .tertiarySystemFill))
                        .clipShape(Circle())
                }

                TextField("发送消息…", text: $draft)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(AppTheme.groupedBackground)
                    .clipShape(Capsule())

                Button {
                    Task { await send() }
                } label: {
                    Group {
                        if isSending {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "paperplane.fill")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(canSend ? AppTheme.primary : AppTheme.primary.opacity(0.4))
                    .clipShape(Circle())
                }
                .disabled(!canSend)
            }

            if showAttach {
                Text("图片 / 卡片附件下一阶段接入")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    private func loadMessages() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let myId = session.currentUserId ?? ""
            bubbles = try await session.messageService.messages(with: thread.peer.id, myUserId: myId)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        isSending = true
        defer { isSending = false }
        do {
            _ = try await session.messageService.send(toUserId: thread.peer.id, content: text)
            draft = ""
            bubbles.append(.text(text, isMine: true))
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
