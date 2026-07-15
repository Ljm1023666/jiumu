import SwiftUI

struct OrdersListView: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all = "全部"
        case inProgress = "进行中"
        case waiting = "待验收"
        case completed = "已完成"
        case disputed = "争议"

        var id: String { rawValue }
    }

    @Environment(AppSession.self) private var session
    @State private var filter: Filter = .all
    @State private var orders: [Order] = []
    @State private var isLoading = false
    @State private var loadError: String?

    private var filteredOrders: [Order] {
        switch filter {
        case .all: orders
        case .inProgress: orders.filter { $0.stage == .inProgress || $0.stage == .accepted }
        case .waiting: orders.filter { $0.stage == .waitingReview }
        case .completed: orders.filter { $0.stage == .completed }
        case .disputed: orders.filter { $0.stage == .disputed }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    summaryStrip

                    if let loadError {
                        errorBlock(loadError)
                    } else if isLoading && orders.isEmpty {
                        ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                    } else if filteredOrders.isEmpty {
                        ContentUnavailableView("暂无订单", systemImage: "doc.text", description: Text("正式接单后会出现在这里"))
                            .padding(.top, 40)
                    } else {
                        orderCards
                    }
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.bottom, 24)
            }
            .background(AppTheme.groupedBackground.ignoresSafeArea())
            .navigationTitle("订单")
            .navigationBarTitleDisplayMode(.large)
            .refreshable { await loadOrders() }
            .safeAreaInset(edge: .top, spacing: 0) {
                Picker("筛选", selection: $filter) {
                    ForEach(Filter.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.bottom, 8)
                .background(AppTheme.surface.opacity(0.9))
            }
            .navigationDestination(for: Order.self) { order in
                OrderDetailView(order: order)
            }
        }
        .tint(AppTheme.primary)
        .task { await loadOrders() }
    }

    private var summaryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("进行中 \(orders.filter { $0.stage == .inProgress || $0.stage == .accepted }.count)", active: filter == .inProgress, color: AppTheme.primary)
                chip("待验收 \(orders.filter { $0.stage == .waitingReview }.count)", active: filter == .waiting, color: AppTheme.primary)
                chip("争议 \(orders.filter { $0.stage == .disputed }.count)", active: filter == .disputed, color: AppTheme.error)
            }
        }
        .padding(.top, 8)
    }

    private func chip(_ title: String, active: Bool, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(active ? Color.white : color)
                .frame(width: 6, height: 6)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : AppTheme.onSurface)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(active ? color : AppTheme.surface)
        .clipShape(Capsule())
    }

    private var orderCards: some View {
        VStack(spacing: 12) {
            ForEach(filteredOrders) { order in
                NavigationLink(value: order) {
                    orderCard(order)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func orderCard(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(order.stage.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.primary)
                Spacer()
                Text(order.dealAmount.currencyText)
                    .font(.headline.monospacedDigit())
            }
            Text(order.demand.title)
                .font(.body.weight(.semibold))
                .foregroundStyle(AppTheme.onSurface)
                .lineLimit(2)
            HStack {
                Text(order.provider.name)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryLabel)
                Spacer()
                Text(order.submittedAtText)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }
        }
        .padding(16)
        .jiumuCard()
    }

    private func errorBlock(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
            Button("重新加载") { Task { await loadOrders() } }
        }
        .padding(16)
        .jiumuCard()
    }

    private func loadOrders() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }
        do {
            orders = try await session.orderService.list()
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
