import SwiftUI

struct MessagesView: View {
    @Environment(AppSession.self) private var session
    @State private var searchText = ""
    @State private var threads: [ChatThread] = []
    @State private var isLoading = false
    @State private var loadError: String?

    private var filtered: [ChatThread] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return threads }
        return threads.filter {
            $0.peer.name.localizedCaseInsensitiveContains(q)
                || $0.preview.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let loadError {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(loadError)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryLabel)
                            Button("重新加载") { Task { await loadThreads() } }
                        }
                        .padding(16)
                        .jiumuCard()
                    } else if isLoading && threads.isEmpty {
                        ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                    } else if filtered.isEmpty {
                        ContentUnavailableView("暂无消息", systemImage: "bubble.left.and.bubble.right", description: Text("请求接单并沟通后会出现会话"))
                            .padding(.top, 40)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(filtered) { thread in
                                NavigationLink(value: thread) {
                                    MessageRowView(thread: thread)
                                }
                                .buttonStyle(.plain)

                                if thread.id != filtered.last?.id {
                                    Divider().padding(.leading, 76)
                                }
                            }
                        }
                        .jiumuCard()
                    }
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.bottom, 24)
            }
            .background(AppTheme.groupedBackground.ignoresSafeArea())
            .navigationTitle("消息")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "搜索联系人或内容")
            .refreshable { await loadThreads() }
            .navigationDestination(for: ChatThread.self) { thread in
                ChatDetailView(thread: thread)
            }
        }
        .tint(AppTheme.primary)
        .task {
            await loadThreads()
            await session.refreshUnread()
        }
    }

    private func loadThreads() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }
        do {
            threads = try await session.messageService.conversations()
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

private struct MessageRowView: View {
    let thread: ChatThread

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(AppTheme.primary.opacity(0.15))
                .frame(width: 48, height: 48)
                .overlay {
                    Text(String(thread.peer.name.prefix(1)))
                        .font(.headline)
                        .foregroundStyle(AppTheme.primary)
                }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(thread.peer.name)
                        .font(.body.weight(.semibold))
                    Spacer()
                    Text(thread.timeText)
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryLabel)
                }
                HStack {
                    Text(thread.preview)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                        .lineLimit(1)
                    Spacer()
                    if thread.unreadCount > 0 {
                        Text("\(thread.unreadCount)")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.error)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
