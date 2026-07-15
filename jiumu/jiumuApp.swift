import SwiftUI

@main
struct jiumuApp: App {
    @State private var session = AppSession()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(session)
                .tint(AppTheme.primary)
        }
    }
}
