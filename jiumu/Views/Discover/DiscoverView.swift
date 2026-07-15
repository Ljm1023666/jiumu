import SwiftUI

struct DiscoverView: View {
    @Environment(AppSession.self) private var session
    @State private var demands: [Demand] = []
    @State private var isLoading = false
    @State private var loadError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 24) {
                    NavigationLink {
                        LoopDiscoverView()
                    } label: {
                        earthLoopEntry
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("附近需求")
                                .font(.title2.bold())
                            Spacer()
                            if isLoading {
                                ProgressView()
                            }
                        }

                        if let loadError {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(loadError)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.secondaryLabel)
                                Button("重新加载") {
                                    Task { await loadDemands() }
                                }
                                .font(.subheadline)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(uiColor: .secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        } else if demands.isEmpty && !isLoading {
                            Text("暂无需求，稍后再来看看")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryLabel)
                                .padding(16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(uiColor: .secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        } else {
                            VStack(spacing: 0) {
                                ForEach(demands) { demand in
                                    NavigationLink(value: demand) {
                                        DemandRowView(demand: demand)
                                    }
                                    .buttonStyle(.plain)

                                    if demand.id != demands.last?.id {
                                        Divider().padding(.leading, 16)
                                    }
                                }
                            }
                            .background(Color(uiColor: .secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("发现")
            .searchable(text: .constant(""), prompt: "搜索附近需求")
            .navigationDestination(for: Demand.self) { demand in
                DemandDetailView(demand: demand)
            }
            .refreshable {
                await loadDemands()
            }
        }
        .tint(AppTheme.primary)
        .task {
            await loadDemands()
        }
    }

    private func loadDemands() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }

        do {
            demands = try await session.demandService.searchDemands()
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            demands = []
        }
    }

    private var earthLoopEntry: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("可用地回")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Text("用人可提交的输入，调用接口直接拿回结果")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "arrow.right.circle.fill")
                .font(.title2)
                .foregroundStyle(AppTheme.primary)
                .accessibilityHidden(true)
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [AppTheme.primary.opacity(0.12), AppTheme.surface],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("打开地回发现")
    }
}

private struct DemandRowView: View {
    let demand: Demand

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(demand.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Text(demand.minPrice.currencyText)
                    .font(.headline)
                    .foregroundStyle(AppTheme.primary)
            }

            Text(demand.expectedOutcome)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            HStack(spacing: 12) {
                Label(demand.distanceText, systemImage: "location")
                Label("\(demand.applicantCount)/\(demand.applicantLimit)", systemImage: "person.2")
                if demand.state == .urgent {
                    Text("急")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.urgent)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(16)
    }
}

#Preview {
    DiscoverView()
        .environment(AppSession())
}
