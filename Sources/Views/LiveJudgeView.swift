import SwiftUI

/// 店頭の「今まさに選んでいる」瞬間に、商品を足していくと即座に4段階判定するライブ判定画面。
/// 商品名を入力するとマスタにあいまいマッチして判定対象にする（マスタに無くても可）。
struct LiveJudgeView: View {
    @EnvironmentObject var appState: AppState
    @State private var entries: [BasketEntry] = []
    @State private var query = ""
    @FocusState private var searchFocused: Bool
    @State private var showSaved = false

    private let store = DataStore.shared

    private var resolvedIds: [String] { entries.compactMap { $0.resolvedId } }
    private var result: JudgmentResult? { store.judge(resolvedIds) }

    var body: some View {
        VStack(spacing: 0) {
            verdictHeader
            searchBar
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !query.isEmpty { suggestions }
                    if !entries.isEmpty { basket }
                    if let result, !result.replacements.isEmpty { addToImprove(result) }
                    if entries.isEmpty && query.isEmpty { emptyHint }
                }
                .padding(16)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("コンビニで選ぶ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !entries.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("クリア") { entries.removeAll() }
                }
            }
        }
        .alert("食事記録に保存しました", isPresented: $showSaved) {
            Button("OK", role: .cancel) {}
        }
    }

    // MARK: - 上部の判定（常時表示）

    private var verdictHeader: some View {
        VStack(spacing: 8) {
            if let result {
                RatingBadge(rating: result.rating)
                Text(result.reason)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("今カゴに入れるものを足してください")
                    .font(.headline)
                    .foregroundStyle(Theme.textSecondary)
                Text("商品名を入力すると、その場で判定します")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            (result?.rating.color ?? Theme.accent).opacity(0.12)
        )
        .overlay(alignment: .bottom) {
            Rectangle().fill(result?.rating.color ?? Theme.accent).frame(height: 3)
        }
    }

    // MARK: - 検索バー

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("商品名を入力（例: サラダチキン、味噌ラーメン）", text: $query)
                .focused($searchFocused)
                .submitLabel(.done)
                .onSubmit { addFreeText() }
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(Theme.card)
        .overlay(alignment: .bottom) { Divider() }
    }

    // MARK: - 検索候補

    private var suggestions: some View {
        let matches = store.search(query).prefix(12)
        return VStack(alignment: .leading, spacing: 10) {
            if matches.isEmpty {
                Text("一覧にない商品です").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("候補をタップで追加").font(.caption).foregroundStyle(.secondary)
                FlowLayout(spacing: 8) {
                    ForEach(Array(matches)) { food in
                        Button { add(food) } label: { foodChip(food.name, color: food.defaultRating.color) }
                            .buttonStyle(.plain)
                    }
                }
            }
            Button { addFreeText() } label: {
                Label("「\(query)」をそのまま追加", systemImage: "plus.circle.fill")
                    .font(.callout.weight(.semibold))
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - カゴ

    private var basket: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("カゴの中（\(entries.count)）").font(.headline)
                Spacer()
                Button {
                    saveToLog()
                } label: {
                    Label("記録に保存", systemImage: "calendar.badge.plus").font(.subheadline)
                }
            }
            .padding(.bottom, 8)

            ForEach(entries) { entry in
                HStack(spacing: 10) {
                    Circle()
                        .fill(entry.ratingColor)
                        .frame(width: 9, height: 9)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.label).font(.body)
                        if let note = entry.note {
                            Text(note).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if let r = entry.rating {
                        Text(r.label).font(.caption).foregroundStyle(r.color)
                    }
                    Button { remove(entry) } label: {
                        Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 8)
                Divider()
            }

            if let result, !result.cautions.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(result.cautions.prefix(2), id: \.self) { c in
                        Label(c, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .labelStyle(TopAlignedLabelStyle(color: .orange))
                    }
                }
                .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - 足すと良い候補（置き換え案）

    private func addToImprove(_ result: JudgmentResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("足す・置き換えると良いもの", systemImage: "arrow.up.heart")
                .font(.subheadline.bold()).foregroundStyle(Theme.accent)
            FlowLayout(spacing: 8) {
                ForEach(result.replacements) { food in
                    Button { add(food) } label: { foodChip(food.name, color: food.defaultRating.color, plus: true) }
                        .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private var emptyHint: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("使い方").font(.headline)
            Label("コンビニで手に取った商品名を入力", systemImage: "1.circle")
            Label("候補をタップ、または「そのまま追加」", systemImage: "2.circle")
            Label("上の判定を見て、足す/やめるを決める", systemImage: "3.circle")
        }
        .font(.callout)
        .foregroundStyle(Theme.textSecondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func foodChip(_ text: String, color: Color, plus: Bool = false) -> some View {
        HStack(spacing: 5) {
            if plus { Image(systemName: "plus").font(.caption2) }
            else { Circle().fill(color).frame(width: 7, height: 7) }
            Text(text).font(.subheadline)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Capsule().fill(Color(.tertiarySystemBackground)))
        .overlay(Capsule().stroke(Color(.separator), lineWidth: 1))
        .foregroundStyle(Theme.textPrimary)
    }

    // MARK: - 操作

    private func add(_ food: FoodItem) {
        entries.append(BasketEntry(label: food.name, resolvedId: food.id, asResolvedName: nil))
        query = ""
    }

    private func addFreeText() {
        let t = query.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        let resolved = store.resolveFood(text: t)
        entries.append(BasketEntry(label: t, resolvedId: resolved?.id, asResolvedName: resolved?.name))
        query = ""
    }

    private func remove(_ entry: BasketEntry) {
        entries.removeAll { $0.id == entry.id }
    }

    private func saveToLog() {
        let ids = entries.compactMap { $0.resolvedId }
        let freeTexts = entries.filter { $0.resolvedId == nil }.map { $0.label }
        guard !ids.isEmpty || !freeTexts.isEmpty else { return }
        let log = MealLog(date: Date(), mealType: suggestedMealType(), foodItemIds: ids, freeTextItems: freeTexts)
        appState.upsertMealLog(log)
        showSaved = true
    }

    private func suggestedMealType() -> MealType {
        switch Calendar.current.component(.hour, from: Date()) {
        case 4..<11: return .breakfast
        case 11..<15: return .lunch
        case 15..<18: return .snack
        default: return .dinner
        }
    }
}

/// カゴの1品。マスタに解決できたものは resolvedId を持ち判定に反映される。
struct BasketEntry: Identifiable {
    let id = UUID()
    let label: String
    let resolvedId: String?
    let asResolvedName: String?

    init(label: String, resolvedId: String?, asResolvedName: String?) {
        self.label = label
        self.resolvedId = resolvedId
        self.asResolvedName = asResolvedName
    }

    private var food: FoodItem? { resolvedId.flatMap { DataStore.shared.food($0) } }
    var rating: Rating? { food?.defaultRating }
    var ratingColor: Color { rating?.color ?? Color(.systemGray3) }

    var note: String? {
        if resolvedId == nil { return "一覧にない商品（判定対象外）" }
        if let asResolvedName, asResolvedName != label { return "\(asResolvedName) として判定" }
        return nil
    }
}
