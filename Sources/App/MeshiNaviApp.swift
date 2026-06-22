import SwiftUI

@main
struct MeshiNaviApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var premium = PremiumStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(premium)
                .appDynamicText(appState.useLargeText)
                .tint(Theme.accent)
        }
    }
}

/// 初回免責同意の状態でルーティングする
struct RootView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        if appState.hasAgreedConsent {
            HomeView()
        } else {
            ConsentView()
        }
    }
}
