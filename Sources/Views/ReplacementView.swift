import SwiftUI

/// 置き換え提案画面。悪い習慣を現実的な代替に置き換える。
struct ReplacementView: View {
    private let rules = DataStore.shared.replacements

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                Text("やめたい・減らしたい習慣を選ぶと、現実的な置き換え候補を提案します。")
                    .font(.callout)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(rules) { rule in
                    NavigationLink {
                        ReplacementDetailView(rule: rule)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(rule.badHabitTitle)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("置き換え候補 \(rule.replacementFoodIds.count) 件")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                        .padding(16)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("置き換え提案")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 置き換え提案の詳細
struct ReplacementDetailView: View {
    let rule: ReplacementRule
    private let store = DataStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if !rule.badFoodIds.isEmpty {
                    section(title: "見直したいもの", color: .red) {
                        ForEach(store.foods(rule.badFoodIds)) { f in
                            foodRow(f)
                        }
                    }
                }

                section(title: "置き換え候補", color: Theme.accent) {
                    ForEach(store.foods(rule.replacementFoodIds)) { f in
                        foodRow(f)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("ポイント", systemImage: "lightbulb.fill")
                        .font(.headline)
                        .foregroundStyle(.orange)
                    Text(rule.explanation)
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(rule.badHabitTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section<Content: View>(title: String, color: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).foregroundStyle(color)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func foodRow(_ food: FoodItem) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "circle.fill").font(.system(size: 7)).foregroundStyle(food.defaultRating.color)
            Text(food.name).font(.body)
            Spacer()
            Text(food.defaultRating.label).font(.caption).foregroundStyle(food.defaultRating.color)
        }
    }
}
