import SwiftUI

/// 食事記録（カレンダー連動）。月カレンダーで記録のある日を色分けし、日を選ぶとその日の記録を表示・追加できる。
struct MealLogView: View {
    @EnvironmentObject var appState: AppState
    @State private var monthAnchor = Calendar.current.startOfDay(for: Date())
    @State private var selectedDay = Calendar.current.startOfDay(for: Date())
    @State private var editing: MealLog?

    private let cal = Calendar.current
    private let store = DataStore.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                calendarCard
                dayCard
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("食事記録")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.mealReview) {
                    Image(systemName: "chart.bar.xaxis")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { startAdd() } label: { Image(systemName: "plus") }
            }
        }
        .sheet(item: $editing) { log in
            MealLogEditView(log: log) { appState.upsertMealLog($0) }
        }
    }

    // MARK: - カレンダー

    private var calendarCard: some View {
        VStack(spacing: 12) {
            HStack {
                Button { shiftMonth(-1) } label: { Image(systemName: "chevron.left").font(.headline) }
                Spacer()
                Text(monthTitle).font(.headline)
                Spacer()
                Button { shiftMonth(1) } label: { Image(systemName: "chevron.right").font(.headline) }
            }

            HStack(spacing: 0) {
                ForEach(["日","月","火","水","木","金","土"], id: \.self) { w in
                    Text(w).font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }

            let days = monthDays()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day)
                    } else {
                        Color.clear.frame(height: 44)
                    }
                }
            }
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = cal.isDate(day, inSameDayAs: selectedDay)
        let isToday = cal.isDateInToday(day)
        let rating = dayRating(day)
        return Button {
            selectedDay = day
        } label: {
            VStack(spacing: 3) {
                Text("\(cal.component(.day, from: day))")
                    .font(.callout)
                    .fontWeight(isToday ? .bold : .regular)
                    .foregroundStyle(isSelected ? .white : Theme.textPrimary)
                Circle()
                    .fill(rating?.color ?? .clear)
                    .frame(width: 7, height: 7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Theme.accent : (isToday ? Theme.accent.opacity(0.12) : Color.clear))
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 選択日の記録

    private var dayCard: some View {
        let logs = appState.mealLogs(on: selectedDay)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(daySelectedTitle).font(.headline)
                Spacer()
                if let r = dayRating(selectedDay) { RatingBadge(rating: r, compact: true) }
            }

            if logs.isEmpty {
                Text("この日の記録はまだありません。右上の＋、または下のボタンから追加できます。")
                    .font(.callout).foregroundStyle(.secondary)
            } else {
                ForEach(logs) { log in
                    logRow(log)
                }
            }

            Button { startAdd() } label: {
                Label("食事を記録する", systemImage: "plus.circle.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func logRow(_ log: MealLog) -> some View {
        let names = store.foods(log.foodItemIds).map { $0.name } + log.freeTextItems
        let rating = store.judge(log.foodItemIds)?.rating
        return Button { editing = log } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: log.mealType.systemImage)
                    .foregroundStyle(Theme.accent).frame(width: 26)
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(log.mealType.label).font(.subheadline.bold())
                        if let rating { Text(rating.label).font(.caption2).foregroundStyle(rating.color) }
                    }
                    Text(names.isEmpty ? "（内容なし）" : names.joined(separator: "、"))
                        .font(.callout).foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !log.memo.isEmpty {
                        Text(log.memo).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - ロジック

    /// その日の記録（マスタ食品）を合算した判定（カレンダーの色分け用）
    private func dayRating(_ day: Date) -> Rating? {
        let ids = appState.mealLogs(on: day).flatMap { $0.foodItemIds }
        guard !ids.isEmpty else {
            // 自由入力のみの記録がある場合は色なしでも記録ありを示せないので、灰でなくnil
            return appState.hasLog(on: day) ? .ok : nil
        }
        return store.judge(ids)?.rating
    }

    private func startAdd() {
        editing = MealLog(date: selectedDay, mealType: suggestedMealType(), foodItemIds: [], freeTextItems: [])
    }

    private func suggestedMealType() -> MealType {
        let hour = cal.component(.hour, from: Date())
        switch hour {
        case 4..<11: return .breakfast
        case 11..<15: return .lunch
        case 15..<18: return .snack
        default: return .dinner
        }
    }

    private func shiftMonth(_ delta: Int) {
        if let d = cal.date(byAdding: .month, value: delta, to: monthAnchor) {
            monthAnchor = d
        }
    }

    private func monthDays() -> [Date?] {
        guard let interval = cal.dateInterval(of: .month, for: monthAnchor) else { return [] }
        let first = interval.start
        let firstWeekday = cal.component(.weekday, from: first) // 1=日
        let leading = firstWeekday - 1
        let daysInMonth = cal.range(of: .day, in: .month, for: monthAnchor)?.count ?? 30
        var cells: [Date?] = Array(repeating: nil, count: leading)
        for i in 0..<daysInMonth {
            if let d = cal.date(byAdding: .day, value: i, to: first) { cells.append(cal.startOfDay(for: d)) }
        }
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy年 M月"
        return f.string(from: monthAnchor)
    }

    private var daySelectedTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日(E)"
        return f.string(from: selectedDay)
    }
}

/// 食事記録の追加・編集
struct MealLogEditView: View {
    @State var log: MealLog
    let onSave: (MealLog) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var showPicker = false

    private let store = DataStore.shared
    private var result: JudgmentResult? { store.judge(log.foodItemIds) }

    var body: some View {
        NavigationStack {
            Form {
                Section("いつ") {
                    DatePicker("日付", selection: $log.date, displayedComponents: .date)
                    Picker("区分", selection: $log.mealType) {
                        ForEach(MealType.allCases) { Text($0.label).tag($0) }
                    }
                }

                Section("食べたもの") {
                    if log.foodItemIds.isEmpty && log.freeTextItems.isEmpty {
                        Text("まだ選んでいません").foregroundStyle(.secondary)
                    } else {
                        ForEach(store.foods(log.foodItemIds)) { f in
                            HStack {
                                Image(systemName: "circle.fill").font(.system(size: 7)).foregroundStyle(f.defaultRating.color)
                                Text(f.name)
                            }
                        }
                        ForEach(log.freeTextItems, id: \.self) { t in
                            HStack { Image(systemName: "pencil").font(.caption2).foregroundStyle(.secondary); Text(t) }
                        }
                    }
                    Button {
                        showPicker = true
                    } label: {
                        Label("食品を選ぶ・追加する", systemImage: "plus.circle")
                    }
                }

                if let result {
                    Section("判定") {
                        HStack { Text("この食事の判定"); Spacer(); RatingBadge(rating: result.rating, compact: true) }
                        Text(result.reason).font(.callout).foregroundStyle(.secondary)
                    }
                }

                Section("メモ") {
                    TextField("自由記入", text: $log.memo, axis: .vertical).lineLimit(2...5)
                }
            }
            .navigationTitle("食事を記録")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { onSave(log); dismiss() }
                        .disabled(log.foodItemIds.isEmpty && log.freeTextItems.isEmpty)
                }
            }
            .sheet(isPresented: $showPicker) {
                FoodPickerView(selectedIds: $log.foodItemIds, freeTextItems: $log.freeTextItems) {}
            }
        }
    }
}
