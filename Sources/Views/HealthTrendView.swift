import SwiftUI

/// 健診メモの数値推移を項目別に折れ線グラフで表示する。診断・治療判断は行わない。
struct HealthTrendView: View {
    @EnvironmentObject var appState: AppState
    @State private var metric: HealthMetric = .triglyceride

    private var sortedMemos: [HealthMemo] {
        appState.healthMemos.sorted { $0.date < $1.date }
    }

    private var points: [TrendPoint] {
        sortedMemos.compactMap { memo in
            guard let v = metric.value(from: memo) else { return nil }
            return TrendPoint(date: memo.date, value: v)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("健診メモに入力した数値の推移です。診断や治療判断は医師にご相談ください。")
                    .font(.callout).foregroundStyle(Theme.textSecondary)

                metricPicker

                if points.count < 1 {
                    ContentUnavailableView {
                        Label("「\(metric.label)」のデータがありません", systemImage: "chart.xyaxis.line")
                    } description: {
                        Text("健診メモに\(metric.label)の数値を入力すると、ここに推移が表示されます。")
                    }
                    .padding(.top, 30)
                } else {
                    summaryCard
                    chartCard
                    historyCard
                }

                Text("※ 基準値や数値の意味、対処は医師・管理栄養士にご相談ください。")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("健診の推移")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - 項目選択

    private var metricPicker: some View {
        FlowLayout(spacing: 8) {
            ForEach(HealthMetric.allCases) { m in
                let isOn = metric == m
                let count = countWithValue(m)
                Button { metric = m } label: {
                    Text(m.label + (count > 0 ? " (\(count))" : ""))
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Capsule().fill(isOn ? Theme.accent : Color(.tertiarySystemBackground)))
                        .foregroundStyle(isOn ? .white : Theme.textPrimary)
                        .overlay(Capsule().stroke(Color(.separator), lineWidth: isOn ? 0 : 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func countWithValue(_ m: HealthMetric) -> Int {
        appState.healthMemos.compactMap { m.value(from: $0) }.count
    }

    // MARK: - サマリ

    private var summaryCard: some View {
        let latest = points.last!
        let prev = points.count >= 2 ? points[points.count - 2] : nil
        let values = points.map { $0.value }
        return HStack(spacing: 12) {
            summaryItem(title: "最新", value: format(latest.value), unit: metric.unit, color: Theme.accent)
            summaryItem(title: "前回比", value: deltaText(latest, prev), unit: "", color: deltaColor(latest, prev))
            summaryItem(title: "最小〜最大",
                        value: "\(format(values.min() ?? 0))〜\(format(values.max() ?? 0))",
                        unit: "", color: .blue)
        }
    }

    private func summaryItem(title: String, value: String, unit: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption).foregroundStyle(Theme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.title3.bold()).foregroundStyle(color).minimumScaleFactor(0.6).lineLimit(1)
                if !unit.isEmpty { Text(unit).font(.caption2).foregroundStyle(Theme.textSecondary) }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - グラフ

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(metric.label) の推移（\(metric.unit)）").font(.headline)
            LineChartView(points: points)
                .frame(height: 200)
            HStack {
                Text(dateLabel(points.first!.date)).font(.caption2).foregroundStyle(.secondary)
                Spacer()
                if points.count > 1 { Text(dateLabel(points.last!.date)).font(.caption2).foregroundStyle(.secondary) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - 履歴

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("入力履歴").font(.headline)
            ForEach(points.reversed()) { p in
                HStack {
                    Text(dateLabel(p.date)).font(.callout).foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Text("\(format(p.value)) \(metric.unit)").font(.callout.weight(.medium))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    // MARK: - ヘルパ

    private func deltaText(_ latest: TrendPoint, _ prev: TrendPoint?) -> String {
        guard let prev else { return "—" }
        let d = latest.value - prev.value
        let arrow = d > 0 ? "▲" : (d < 0 ? "▼" : "→")
        return "\(arrow)\(format(abs(d)))"
    }

    private func deltaColor(_ latest: TrendPoint, _ prev: TrendPoint?) -> Color {
        guard let prev else { return Theme.textSecondary }
        let d = latest.value - prev.value
        if d == 0 { return Theme.textSecondary }
        let improved = metric.lowerIsBetter ? (d < 0) : (d > 0)
        return improved ? Rating.recommend.color : Rating.caution.color
    }

    private func format(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }

    private func dateLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yy/M/d"
        return f.string(from: date)
    }
}

struct TrendPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

/// 依存ライブラリなしの折れ線グラフ。
struct LineChartView: View {
    let points: [TrendPoint]

    private let leftInset: CGFloat = 38
    private let bottomInset: CGFloat = 8
    private let topInset: CGFloat = 12

    var body: some View {
        GeometryReader { geo in
            let plot = CGRect(
                x: leftInset,
                y: topInset,
                width: max(geo.size.width - leftInset - 8, 1),
                height: max(geo.size.height - topInset - bottomInset, 1)
            )
            let bounds = valueBounds()
            let pts = positions(in: plot, bounds: bounds)

            ZStack(alignment: .topLeading) {
                gridAndLabels(plot: plot, bounds: bounds)

                if pts.count >= 2 {
                    linePath(pts).stroke(Theme.accent, lineWidth: 2.5)
                    areaPath(pts, bottom: plot.maxY)
                        .fill(LinearGradient(colors: [Theme.accent.opacity(0.25), Theme.accent.opacity(0.02)],
                                             startPoint: .top, endPoint: .bottom))
                }
                ForEach(Array(pts.enumerated()), id: \.offset) { _, pt in
                    Circle().fill(Theme.accent)
                        .frame(width: 7, height: 7)
                        .position(pt)
                }
            }
        }
    }

    private func valueBounds() -> (min: Double, max: Double) {
        let values = points.map { $0.value }
        var lo = values.min() ?? 0
        var hi = values.max() ?? 1
        if lo == hi { lo -= 1; hi += 1 } // 単一値や水平のときの余白
        let pad = (hi - lo) * 0.15
        return (lo - pad, hi + pad)
    }

    private func positions(in plot: CGRect, bounds: (min: Double, max: Double)) -> [CGPoint] {
        guard !points.isEmpty else { return [] }
        let n = points.count
        return points.enumerated().map { i, p in
            let x = n == 1 ? plot.midX : plot.minX + plot.width * CGFloat(i) / CGFloat(n - 1)
            let t = (p.value - bounds.min) / (bounds.max - bounds.min)
            let y = plot.maxY - CGFloat(t) * plot.height
            return CGPoint(x: x, y: y)
        }
    }

    private func linePath(_ pts: [CGPoint]) -> Path {
        var path = Path()
        guard let first = pts.first else { return path }
        path.move(to: first)
        for p in pts.dropFirst() { path.addLine(to: p) }
        return path
    }

    private func areaPath(_ pts: [CGPoint], bottom: CGFloat) -> Path {
        var path = Path()
        guard let first = pts.first, let last = pts.last else { return path }
        path.move(to: CGPoint(x: first.x, y: bottom))
        path.addLine(to: first)
        for p in pts.dropFirst() { path.addLine(to: p) }
        path.addLine(to: CGPoint(x: last.x, y: bottom))
        path.closeSubpath()
        return path
    }

    private func gridAndLabels(plot: CGRect, bounds: (min: Double, max: Double)) -> some View {
        ForEach(0..<3) { i in
            let frac = CGFloat(i) / 2.0
            let y = plot.minY + plot.height * frac
            let value = bounds.max - (bounds.max - bounds.min) * Double(frac)
            ZStack(alignment: .leading) {
                Path { p in
                    p.move(to: CGPoint(x: plot.minX, y: y))
                    p.addLine(to: CGPoint(x: plot.maxX, y: y))
                }.stroke(Color(.separator).opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                Text(shortValue(value))
                    .font(.system(size: 9)).foregroundStyle(.secondary)
                    .position(x: leftInset / 2, y: y)
            }
        }
    }

    private func shortValue(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v.rounded())) : String(format: "%.1f", v)
    }
}
