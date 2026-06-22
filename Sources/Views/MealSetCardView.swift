import SwiftUI

/// シーン別おすすめセットのカードUI
struct MealSetCardView: View {
    let set: MealSet
    @EnvironmentObject var appState: AppState

    private var foods: [FoodItem] { DataStore.shared.foods(set.foodItemIds) }
    private var isFavorited: Bool { appState.isFavorited(foodIds: set.foodItemIds) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Text(set.title)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                RatingBadge(rating: set.rating, compact: true)
            }

            // 食品リスト
            VStack(alignment: .leading, spacing: 8) {
                ForEach(foods) { food in
                    HStack(spacing: 10) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 6))
                            .foregroundStyle(food.defaultRating.color)
                        Text(food.name)
                            .font(.body)
                        Spacer()
                        Text(food.defaultRating.label)
                            .font(.caption)
                            .foregroundStyle(food.defaultRating.color)
                    }
                }
            }

            Divider()

            Text(set.description)
                .font(.callout)
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            if let caution = set.caution {
                infoRow(icon: "exclamationmark.triangle.fill", color: .orange, title: "注意点", text: caution)
            }
            if let point = set.replacementPoint {
                infoRow(icon: "arrow.left.arrow.right", color: .blue, title: "置き換えポイント", text: point)
            }

            Button {
                appState.toggleFavorite(from: set)
            } label: {
                Label(isFavorited ? "お気に入り登録済み" : "お気に入りに登録",
                      systemImage: isFavorited ? "star.fill" : "star")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .tint(isFavorited ? .yellow : Theme.accent)
        }
        .padding(18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }

    private func infoRow(icon: String, color: Color, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.bold()).foregroundStyle(Theme.textSecondary)
                Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
