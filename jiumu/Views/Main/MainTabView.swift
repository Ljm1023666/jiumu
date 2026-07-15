import SwiftUI

struct MainTabView: View {
    @Environment(AppSession.self) private var session
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DiscoverView()
                .tabItem {
                    Label("发现", systemImage: "safari.fill")
                }
                .tag(0)

            OrdersListView()
                .tabItem {
                    Label("订单", systemImage: "checklist")
                }
                .tag(1)

            MessagesView()
                .tabItem {
                    Label("消息", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .badge(session.unreadMessageCount > 0 ? session.unreadMessageCount : 0)
                .tag(2)

            ProfileView()
                .tabItem {
                    Label("我的", systemImage: "person.crop.circle.fill")
                }
                .tag(3)
        }
        .tint(AppTheme.primary)
        .task {
            await session.refreshUnread()
        }
    }
}

#Preview {
    MainTabView()
        .environment(AppSession())
}
