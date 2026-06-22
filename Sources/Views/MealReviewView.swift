import SwiftUI

/// 食事記録のふりかえり。週/月単位で判定の傾向を集計して可視化する。
struct MealReviewView: View {
    @EnvironmentObject var appState: AppState
    @State private var period: ReviewPeriod = .week

    private let cal = Calendar.current
    private let store = DataStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("期間", selection: $period) {
                    ForEach(ReviewPeriod.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)

                let stat = makeStat()

                if stat.totalMeals == 0 {
                    ContentUnavailableView {
                        Label("この期間の記録がありません", systemImage: "chart.bar")
                    } description: {
                        Text("食事記録から食事を記録すると、ここに傾向が表示されます。")
                    }
                    .padding(.top, 30)
                } else {
                    summaryCards(stat)
                    distributionCard(stat)
                    dailyTrendCard(stat)
                    topFoodsCard(stat)
                    adviceCard(stat)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("食事のふりかえり")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - サマリ

    private func summaryCards(_ s: ReviewStat) -> some View {
        HStack(spacing: 12) {
            statCard(title: "記録した日", value: "\(s.loggedDays)", unit: "日", color: Theme.accent)
            statCard(title: "記録した食事", value: "\(s.totalMeals)", unit: "回", color: .blue)
            statCard(title: "良い選択率", value: "\(s.goodRatePercent)", unit: "%", color: goodRateColor(s.goodRatePercent))
        }
    }

    private func statCard(title: String, value: String, unit: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption).foregroundStyle(Theme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.title.bold()).foregroundStyle(color)
                Text(unit).font(.caption).foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - 判定の内訳

    private func distributionCard(_ s: ReviewStat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("判定の内訳").font(.headline)

            // 横積み棒
            GeometryReader { geo in
                HStack(spacing: 0) {
                    ForEach(Rating.allCases) { r in
                        let c = s.ratingCounts[r] ?? 0
                        if c > 0 {
                            Rectangle()
                                .fill(r.color)
                                .frame(width: geo.size.width * CGFloat(c) / CGFloat(max(s.totalMeals, 1)))
                        }
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 18)

            // 凡例
            VStack(spacing: 6) {
                ForEach(Rating.allCases) { r in
                    let c = s.ratingCounts[r] ?? 0
                    HStack(spacing: 8) {
                        Circle().fill(r.color).frame(width: 10, height: 10)
                        Text(r.label).font(.callout)
                        Spacer()
                        Text("\(c)回").font(.callout.weight(.medium)).foregroundStyle(Theme.textSecondary)
                        Text("(\(percent(c, s.totalMeals))%)").font(.caption).foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - 日別の傾向

    private func dailyTrendCard(_ s: ReviewStat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("日別の傾向").font(.headline)
            Text("各日の記録から判定した代表色です。")
                .font(.caption).foregroundStyle(Theme.textSecondary)

            if period == .week {
                weekStrip(s)
            } else {
                monthGrid(s)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func weekStrip(_ s: ReviewStat) -> some View {
        HStack(spacing: 6) {
            ForEach(s.days, id: \.date) { d in
                VStack(spacing: 6) {
                    Text(weekdayLabel(d.date)).font(.caption2).foregroundStyle(.secondary)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(d.rating?.color ?? Color(.tertiarySystemBackground))
                        .frame(height: 40)
                        .overlay(dayCountLabel(d.mealCount))
                    Text("\(cal.component(.day, from: d.date))").font(.caption2).foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func dayCountLabel(_ count: Int) -> some View {
        Text(count > 0 ? "\(count)" : "")
            .font(.caption.bold())
            .foregroundStyle(.white)
    }

    private func monthGrid(_ s: ReviewStat) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 7)
        return LazyVGrid(columns: columns, spacing: 5) {
            ForEach(s.days, id: \.date) { d in
                RoundedRectangle(cornerRadius: 5)
                    .fill(d.rating?.color ?? Color(.tertiarySystemBackground))
                    .aspectRatio(1, contentMode: .fit)
                    .overlay(monthDayLabel(d))
            }
        }
    }

    private func monthDayLabel(_ d: DayStat) -> some View {
        Text("\(cal.component(.day, from: d.date))")
            .font(.system(size: 9))
            .foregroundStyle(d.rating == nil ? Color.secondary : Color.white)
    }

    // MARK: - よく記録した食品

    private func topFoodsCard(_ s: ReviewStat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("よく記録した食品").font(.headline)
            if s.topFoods.isEmpty {
                Text("マスタ食品の記録がありません。").font(.callout).foregroundStyle(.secondary)
            } else {
                let maxCount = s.topFoods.first?.count ?? 1
                ForEach(s.topFoods, id: \.food.id) { item in
                    topFoodRow(item.food, count: item.count, maxCount: maxCount)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func topFoodRow(_ food: FoodItem, count: Int, maxCount: Int) -> some View {
        let ratio = CGFloat(count) / CGFloat(max(maxCount, 1))
        return HStack(spacing: 10) {
            Circle().fill(food.defaultRating.color).frame(width: 8, height: 8)
            Text(food.name).font(.callout).frame(width: 120, alignment: .leading).lineLimit(1)
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.accent.opacity(0.5))
                    .frame(width: max(8, geo.size.width * ratio))
            }
            .frame(height: 14)
            Text("\(count)").font(.caption.weight(.medium)).foregroundStyle(Theme.textSecondary)
        }
    }

    // MARK: - アドバイス

    private func adviceCard(_ s: ReviewStat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("ひとこと", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(.orange)
            Text(advice(for: s)).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - 集計ロジック

    private func makeStat() -> ReviewStat {
        let days = periodDays()
        var ratingCounts: [Rating: Int] = [:]
        var totalMeals = 0
        var loggedDays = 0
        var foodFreq: [String: Int] = [:]
        var dayStats: [DayStat] = []

        for day in days {
            let logs = appState.mealLogs(on: day)
            if !logs.isEmpty { loggedDays += 1 }
            for log in logs {
                totalMeals += 1
                if let r = store.judge(log.foodItemIds)?.rating {
                    ratingCounts[r, default: 0] += 1
                }
                for id in log.foodItemIds { foodFreq[id, default: 0] += 1 }
            }
            let dayIds = logs.flatMap { $0.foodItemIds }
            let dayRating = store.judge(dayIds)?.rating ?? (logs.isEmpty ? nil : .ok)
            dayStats.append(DayStat(date: day, rating: dayRating, mealCount: logs.count))
        }

        let good = (ratingCounts[.recommend] ?? 0) + (ratingCounts[.ok] ?? 0)
        let topFoods = foodFreq.sorted { $0.value > $1.value }.prefix(5).compactMap { kv -> (food: FoodItem, count: Int)? in
            guard let f = store.food(kv.key) else { return nil }
            return (f, kv.value)
        }

        return ReviewStat(
            days: dayStats,
            ratingCounts: ratingCounts,
            totalMeals: totalMeals,
            loggedDays: loggedDays,
            goodMeals: good,
            topFoods: Array(topFoods)
        )
    }

    private func periodDays() -> [Date] {
        let today = cal.startOfDay(for: Date())
        let interval: DateInterval?
        switch period {
        case .week: interval = cal.dateInterval(of: .weekOfYear, for: today)
        case .month: interval = cal.dateInterval(of: .month, for: today)
        }
        guard let interval else { return [today] }
        var days: [Date] = []
        var d = interval.start
        while d < interval.end {
            days.append(cal.startOfDay(for: d))
            guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
        }
        return days
    }

    // MARK: - 表示ヘルパ

    private func advice(for s: ReviewStat) -> String {
        let avoid = (s.ratingCounts[.avoid] ?? 0) + (s.ratingCounts[.caution] ?? 0)
        let rate = s.goodRatePercent
        if s.totalMeals < 3 {
            return "まずは記録を続けるのが第一歩です。気づいたときに、ざっくりでも記録してみましょう。"
        }
        if rate >= 70 {
            return "良い選択が多めです。今のペースを無理なく続けていきましょう。たまの「避けたい」食事は気にしすぎなくて大丈夫です。"
        } else if rate >= 40 {
            return "良い選択と、そうでない選択が半々くらいです。まずは甘い飲み物や菓子パンなど、置き換えやすいものから1つ変えてみましょう。"
        } else {
            return "「量に注意」「今日は避けたい」が多めの期間でした。置き換え提案も参考に、主食を控えめにしてたんぱく質と野菜を足すところから始めてみましょう。（\(avoid)回が注意・避けたい寄りでした）"
        }
    }

    private func goodRateColor(_ p: Int) -> Color {
        switch p {
        case 70...: return Rating.recommend.color
        case 40..<70: return Rating.caution.color
        default: return Rating.avoid.color
        }
    }

    private func percent(_ n: Int, _ total: Int) -> Int {
        total == 0 ? 0 : Int((Double(n) / Double(total) * 100).rounded())
    }

    private func weekdayLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "E"
        return f.string(from: date)
    }
}

enum ReviewPeriod: String, CaseIterable, Identifiable {
    case week, month
    var id: String { rawValue }
    var label: String { self == .week ? "今週" : "今月" }
}

private struct DayStat {
    let date: Date
    let rating: Rating?
    let mealCount: Int
}

private struct ReviewStat {
    let days: [DayStat]
    let ratingCounts: [Rating: Int]
    let totalMeals: Int
    let loggedDays: Int
    let goodMeals: Int
    let topFoods: [(food: FoodItem, count: Int)]

    var goodRatePercent: Int {
        totalMeals == 0 ? 0 : Int((Double(goodMeals) / Double(totalMeals) * 100).rounded())
    }
}
