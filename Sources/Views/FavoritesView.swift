import SwiftUI

/// お気に入り画面
struct FavoritesView: View {
    @EnvironmentObject var appState: AppState
    private let store = DataStore.shared

    var body: some View {
        Group {
            if appState.favorites.isEmpty {
                ContentUnavailableView(
                    "お気に入りはまだありません",
                    systemImage: "star",
                    description: Text("おすすめセットや食品判定から、よく使う組み合わせを登録できます。")
                )
            } else {
                List {
                    ForEach(appState.favorites) { fav in
                        favoriteRow(fav)
                    }
                    .onDelete { indexSet in
                        for i in indexSet { appState.removeFavorite(appState.favorites[i]) }
                    }
                }
            }
        }
        .navigationTitle("お気に入り")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func favoriteRow(_ fav: FavoriteSet) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(fav.title).font(.headline)
                Spacer()
                RatingBadge(rating: fav.rating, compact: true)
            }
            Text(store.foods(fav.foodItemIds).map { $0.name }.joined(separator: "、"))
                .font(.callout)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if !fav.memo.isEmpty {
                Text(fav.memo).font(.caption).foregroundStyle(.secondary)
            }
            if let scene = fav.scene {
                Label(scene.label, systemImage: scene.systemImage)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Text(fav.createdAt.formatted(date: .numeric, time: .omitted))
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}
