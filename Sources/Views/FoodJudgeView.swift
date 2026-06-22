import SwiftUI

/// 食品判定画面。カテゴリから食品を選んで組み合わせを作り、4段階で判定する。
struct FoodJudgeView: View {
    @EnvironmentObject var appState: AppState
    @State private var selected: [String] = []
    @State private var expanded: Set<FoodCategory> = [.staple]
    @State private var showSaveSheet = false
    @State private var favoriteTitle = ""

    private let store = DataStore.shared
    private var result: JudgmentResult? { store.judge(selected) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if selected.isEmpty {
                    Text("食べる予定の食品をタップして選ぶと、組み合わせを4段階で判定します。")
                        .font(.callout)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    selectionSummary
                    if let result {
                        resultCard(result)
                    }
                }

                ForEach(FoodCategory.allCases) { category in
                    categorySection(category)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("食品判定")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !selected.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("クリア") { selected.removeAll() }
                }
            }
        }
        .sheet(isPresented: $showSaveSheet) { saveSheet }
    }

    // MARK: - 選択中サマリ

    private var selectionSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("選択中（\(selected.count)）")
                .font(.headline)
            FlowChips(ids: selected) { id in
                selected.removeAll { $0 == id }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - 判定結果

    private func resultCard(_ result: JudgmentResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("判定")
                    .font(.title3.bold())
                Spacer()
                RatingBadge(rating: result.rating)
            }

            labelBlock(title: "理由", text: result.reason)

            if !result.cautions.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("注意点").font(.caption.bold()).foregroundStyle(Theme.textSecondary)
                    ForEach(result.cautions, id: \.self) { c in
                        Label(c, systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                            .foregroundStyle(Theme.textPrimary)
                            .labelStyle(TopAlignedLabelStyle(color: .orange))
                    }
                }
            }

            if !result.replacements.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("置き換え案").font(.caption.bold()).foregroundStyle(Theme.textSecondary)
                    ForEach(result.replacements) { food in
                        Button {
                            addReplacement(food)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "plus.circle.fill").foregroundStyle(Theme.accent)
                                Text(food.name).font(.callout).foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Text(food.defaultRating.label)
                                    .font(.caption).foregroundStyle(food.defaultRating.color)
                            }
                        }
                    }
                    Text("置き換え案をタップすると選択に追加できます。")
                        .font(.caption2).foregroundStyle(.tertiary)
                }
            }

            Button {
                favoriteTitle = defaultFavoriteTitle()
                showSaveSheet = true
            } label: {
                Label("この組み合わせをお気に入りに保存", systemImage: "star")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .tint(Theme.accent)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .fill(Theme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                        .stroke(result.rating.color.opacity(0.6), lineWidth: 2)
                )
        )
    }

    private func labelBlock(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.bold()).foregroundStyle(Theme.textSecondary)
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - カテゴリ別の食品選択

    private func categorySection(_ category: FoodCategory) -> some View {
        let foods = store.foods(in: category)
        let isOpen = expanded.contains(category)
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                if isOpen { expanded.remove(category) } else { expanded.insert(category) }
            } label: {
                HStack {
                    Label(category.label, systemImage: category.systemImage)
                        .font(.headline)
                    Spacer()
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isOpen {
                FlexibleFoodGrid(foods: foods, selected: selected) { id in
                    toggle(id)
                }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - アクション

    private func toggle(_ id: String) {
        if selected.contains(id) { selected.removeAll { $0 == id } }
        else { selected.append(id) }
    }

    private func addReplacement(_ food: FoodItem) {
        guard !selected.contains(food.id) else { return }
        selected.append(food.id)
    }

    private func defaultFavoriteTitle() -> String {
        let names = store.foods(selected).prefix(2).map { $0.name }
        return names.joined(separator: "＋") + (selected.count > 2 ? " ほか" : "")
    }

    // MARK: - 保存シート

    private var saveSheet: some View {
        NavigationStack {
            Form {
                Section("セット名") {
                    TextField("お気に入りの名前", text: $favoriteTitle)
                }
                Section("内容") {
                    ForEach(store.foods(selected)) { f in
                        Text(f.name)
                    }
                }
            }
            .navigationTitle("お気に入りに保存")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { showSaveSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveFavorite() }
                        .disabled(favoriteTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func saveFavorite() {
        let rating = result?.rating ?? .ok
        appState.addFavorite(FavoriteSet(title: favoriteTitle, foodItemIds: selected, rating: rating))
        showSaveSheet = false
    }
}

/// 上揃えラベル
struct TopAlignedLabelStyle: LabelStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: 8) {
            configuration.icon.foregroundStyle(color)
            configuration.title.fixedSize(horizontal: false, vertical: true)
        }
    }
}
