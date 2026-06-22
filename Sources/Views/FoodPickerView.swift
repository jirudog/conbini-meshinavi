import SwiftUI

/// 食品マスタから複数選択し、マスタにないものは自由入力で足せるピッカー（シート用）。
struct FoodPickerView: View {
    @Binding var selectedIds: [String]
    @Binding var freeTextItems: [String]
    var onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var expanded: Set<FoodCategory> = [.staple]
    @State private var searchText = ""
    @State private var freeTextDraft = ""

    private let store = DataStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !selectedIds.isEmpty || !freeTextItems.isEmpty {
                        selectedSummary
                    }

                    if searchText.isEmpty {
                        ForEach(FoodCategory.allCases) { cat in
                            categorySection(cat)
                        }
                        freeTextEntry
                    } else {
                        searchResults
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .searchable(text: $searchText, prompt: "食品名で検索")
            .navigationTitle("食品を選ぶ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { onDone(); dismiss() }.bold()
                }
            }
        }
    }

    private var selectedSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("選択中（\(selectedIds.count + freeTextItems.count)）").font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(selectedIds, id: \.self) { id in
                    if let f = store.food(id) { chip(f.name) { selectedIds.removeAll { $0 == id } } }
                }
                ForEach(freeTextItems, id: \.self) { txt in
                    chip(txt, isFreeText: true) { freeTextItems.removeAll { $0 == txt } }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func chip(_ text: String, isFreeText: Bool = false, remove: @escaping () -> Void) -> some View {
        Button(action: remove) {
            HStack(spacing: 5) {
                if isFreeText { Image(systemName: "pencil").font(.caption2) }
                Text(text).font(.subheadline)
                Image(systemName: "xmark.circle.fill").font(.caption)
            }
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Theme.accent.opacity(0.15), in: Capsule())
            .foregroundStyle(Theme.accent)
        }
    }

    private func categorySection(_ category: FoodCategory) -> some View {
        let foods = store.foods(in: category)
        let isOpen = expanded.contains(category)
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                if isOpen { expanded.remove(category) } else { expanded.insert(category) }
            } label: {
                HStack {
                    Label("\(category.label)（\(foods.count)）", systemImage: category.systemImage).font(.headline)
                    Spacer()
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down").foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if isOpen {
                FlexibleFoodGrid(foods: foods, selected: selectedIds) { toggle($0) }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private var searchResults: some View {
        let results = store.foods.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        return VStack(alignment: .leading, spacing: 10) {
            Text("検索結果（\(results.count)）").font(.headline)
            if results.isEmpty {
                Text("見つからない場合は、下の自由入力で追加できます。").font(.callout).foregroundStyle(.secondary)
                freeTextEntry
            } else {
                FlexibleFoodGrid(foods: results, selected: selectedIds) { toggle($0) }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private var freeTextEntry: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("リストにないものを追加", systemImage: "plus.circle").font(.headline)
            HStack {
                TextField("例: 焼き魚定食", text: $freeTextDraft)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addFreeText)
                Button("追加", action: addFreeText)
                    .buttonStyle(.bordered)
                    .disabled(freeTextDraft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func toggle(_ id: String) {
        if selectedIds.contains(id) { selectedIds.removeAll { $0 == id } }
        else { selectedIds.append(id) }
    }

    private func addFreeText() {
        let t = freeTextDraft.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty, !freeTextItems.contains(t) else { return }
        freeTextItems.append(t)
        freeTextDraft = ""
    }
}
