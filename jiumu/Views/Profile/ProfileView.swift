import SwiftUI

struct ProfileView: View {
    @Environment(AppSession.self) private var session

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    profileHeader
                    menuSection("我的业务", rows: businessRows, tinted: true)
                    menuSection("支持", rows: supportRows, tinted: false)

                    Button("退出登录", role: .destructive) {
                        Task { await session.logout() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .jiumuCard()
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.bottom, 24)
            }
            .background(AppTheme.groupedBackground.ignoresSafeArea())
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: ProfileRoute.self) { route in
                switch route {
                case .wallet:
                    WalletView()
                case .loops:
                    MyLoopsView()
                case .placeholder(let title):
                    ContentUnavailableView(title, systemImage: "hammer", description: Text("下一阶段接入"))
                        .navigationTitle(title)
                }
            }
        }
        .tint(AppTheme.primary)
    }

    private var profileHeader: some View {
        let name = session.currentUser?.nickname ?? "九木用户"
        let score = session.currentUser?.creditScore ?? 60
        return HStack(spacing: 14) {
            Circle()
                .fill(AppTheme.primary.opacity(0.15))
                .frame(width: 80, height: 80)
                .overlay {
                    Text(String(name.prefix(1)))
                        .font(.largeTitle.weight(.semibold))
                        .foregroundStyle(AppTheme.primary)
                }

            VStack(alignment: .leading, spacing: 6) {
                Text(name)
                    .font(.title.bold())

                Text("信用分 \(score)")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)

                HStack(spacing: 8) {
                    badge(session.currentUser?.certificationLevel ?? "NONE", systemImage: "checkmark.shield.fill", color: AppTheme.primary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .jiumuCard()
    }

    private var businessRows: [ProfileMenuItem] {
        [
            .init("我的需求", "doc.text", .placeholder("我的需求")),
            .init("我的申请", "paperplane", .placeholder("我的申请")),
            .init("我的回", "arrow.triangle.2.circlepath", .loops),
            .init("钱包与托管", "wallet.pass", .wallet),
        ]
    }

    private var supportRows: [ProfileMenuItem] {
        [
            .init("帮助中心", "questionmark.circle", .placeholder("帮助中心")),
            .init("设置", "gearshape", .placeholder("设置")),
        ]
    }

    private func menuSection(_ title: String, rows: [ProfileMenuItem], tinted: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, item in
                NavigationLink(value: item.route) {
                    HStack(spacing: 12) {
                        Image(systemName: item.symbol)
                            .foregroundStyle(tinted ? AppTheme.primary : AppTheme.secondaryLabel)
                            .frame(width: 32, height: 32)
                            .background(
                                tinted
                                    ? AppTheme.primary.opacity(0.1)
                                    : Color(uiColor: .tertiarySystemFill)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        Text(item.title)
                            .font(.body)
                            .foregroundStyle(AppTheme.onSurface)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryLabel)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if index != rows.count - 1 {
                    Divider().padding(.leading, 60)
                }
            }
        }
        .jiumuCard()
    }

    private func badge(_ text: String, systemImage: String, color: Color) -> some View {
        Label(text, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

private enum ProfileRoute: Hashable {
    case wallet
    case loops
    case placeholder(String)
}

private struct ProfileMenuItem: Identifiable {
    var id: String { title }
    let title: String
    let symbol: String
    let route: ProfileRoute

    init(_ title: String, _ symbol: String, _ route: ProfileRoute) {
        self.title = title
        self.symbol = symbol
        self.route = route
    }
}

#Preview {
    ProfileView()
        .environment(AppSession())
}
