import SwiftUI

/// シーン別おすすめセット一覧
struct SceneSetListView: View {
    let scene: MealScene
    @EnvironmentObject var appState: AppState

    private var sets: [MealSet] { DataStore.shared.mealSets(for: scene) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if sets.isEmpty {
                    ContentUnavailableView("準備中です", systemImage: "tray", description: Text("このシーンのおすすめセットは今後追加予定です。"))
                        .padding(.top, 40)
                } else {
                    ForEach(sets) { set in
                        MealSetCardView(set: set)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(scene.label)
        .navigationBarTitleDisplayMode(.large)
    }
}
