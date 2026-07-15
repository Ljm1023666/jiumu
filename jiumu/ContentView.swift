import SwiftUI

struct ContentView: View {
    @Environment(AppSession.self) private var session

    var body: some View {
        Group {
            switch session.state {
            case .bootstrapping:
                launchView
            case .signedOut:
                LoginView(session: session)
            case .signedIn:
                MainTabView()
            case let .serviceUnavailable(message):
                serviceUnavailableView(message: message)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: session.state)
        .task {
            await session.bootstrap()
        }
    }

    private var launchView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("正在连接九木云端…")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.groupedBackground.ignoresSafeArea())
    }

    private func serviceUnavailableView(message: String) -> some View {
        ContentUnavailableView {
            Label("云端暂不可用", systemImage: "cloud.slash")
        } description: {
            Text("\(message)\n\n你的登录凭据仍安全保留。恢复连接后，九木会重新向云端确认账号和业务状态。")
        } actions: {
            Button("重新连接") {
                Task { await session.retryBootstrap() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .background(AppTheme.groupedBackground.ignoresSafeArea())
    }
}

#Preview {
    ContentView()
        .environment(AppSession())
}
