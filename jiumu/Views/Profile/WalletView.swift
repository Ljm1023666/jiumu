import SwiftUI

struct WalletView: View {
    @Environment(AppSession.self) private var session
    @State private var balance: Decimal = 0
    @State private var held: Decimal = 0
    @State private var transactions: [WalletTxn] = []
    @State private var isLoading = false
    @State private var loadError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if let loadError {
                    Text(loadError)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                    Button("重新加载") { Task { await load() } }
                }

                balanceCard
                transactionsSection

                Text("托管资金退还规则指引\n完成退还 100% · 撤回退还 99.99% · 冻结退还 95%")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 24)
        }
        .background(AppTheme.groupedBackground.ignoresSafeArea())
        .navigationTitle("钱包")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if isLoading && transactions.isEmpty {
                ProgressView()
            }
        }
        .refreshable { await load() }
        .task { await load() }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("可用余额")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                Text(balance.moneyText)
                    .font(.largeTitle.bold().monospacedDigit())
                    .foregroundStyle(.white)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("托管中")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.85))
                    Text(held.moneyText)
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.white)
                }
                Spacer()
                Label("平台担保交易，资金可追溯", systemImage: "shield.fill")
                    .font(.caption2)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [AppTheme.primary, AppTheme.primary.opacity(0.85)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var transactionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最近交易")
                .font(.headline)
                .padding(.leading, 4)

            if transactions.isEmpty && !isLoading {
                Text("暂无流水")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .jiumuCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(transactions) { txn in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(txn.isIncome ? AppTheme.primary.opacity(0.12) : Color(uiColor: .tertiarySystemFill))
                                .frame(width: 40, height: 40)
                                .overlay {
                                    Image(systemName: txn.symbol)
                                        .foregroundStyle(txn.isIncome ? AppTheme.primary : AppTheme.secondaryLabel)
                                }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(txn.title)
                                    .font(.callout)
                                Text(txn.timeText)
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.secondaryLabel)
                            }

                            Spacer()

                            Text("\(txn.isIncome ? "+" : "-")\(txn.amount.moneyText)")
                                .font(.callout.monospacedDigit().weight(txn.isIncome ? .semibold : .regular))
                                .foregroundStyle(txn.isIncome ? AppTheme.primary : AppTheme.onSurface)
                        }
                        .padding(16)

                        if txn.id != transactions.last?.id {
                            Divider().padding(.leading, 68)
                        }
                    }
                }
                .jiumuCard()
            }
        }
    }

    private func load() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }
        do {
            async let summaryTask = session.walletService.summary()
            async let ledgerTask = session.walletService.ledger()
            let summary = try await summaryTask
            let ledger = try await ledgerTask
            balance = summary.balance.value
            held = summary.held.value
            transactions = session.walletService.mapTransactions(ledger)
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
