import SwiftUI

/// 折り返しレイアウト（iOS 16+ の Layout を使用）
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rows: [[LayoutSubviews.Element]] = [[]]
        var x: CGFloat = 0
        var totalHeight: CGFloat = 0
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, !rows[rows.count - 1].isEmpty {
                rows.append([])
                totalHeight += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            rows[rows.count - 1].append(view)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        totalHeight += rowHeight
        return CGSize(width: maxWidth == .infinity ? x : maxWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// 選択中の食品をチップ表示（タップで削除）
struct FlowChips: View {
    let ids: [String]
    let onRemove: (String) -> Void

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(ids, id: \.self) { id in
                if let food = DataStore.shared.food(id) {
                    Button {
                        onRemove(id)
                    } label: {
                        HStack(spacing: 5) {
                            Text(food.name).font(.subheadline)
                            Image(systemName: "xmark.circle.fill").font(.caption)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Theme.accent.opacity(0.15), in: Capsule())
                        .foregroundStyle(Theme.accent)
                    }
                }
            }
        }
    }
}

/// 選択可能な食品ボタンを折り返し表示
struct FlexibleFoodGrid: View {
    let foods: [FoodItem]
    let selected: [String]
    let onTap: (String) -> Void

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(foods) { food in
                let isOn = selected.contains(food.id)
                Button {
                    onTap(food.id)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 7))
                            .foregroundStyle(food.defaultRating.color)
                        Text(food.name)
                            .font(.subheadline)
                        if isOn {
                            Image(systemName: "checkmark").font(.caption.bold())
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        Capsule().fill(isOn ? Theme.accent : Color(.tertiarySystemBackground))
                    )
                    .foregroundStyle(isOn ? .white : Theme.textPrimary)
                    .overlay(
                        Capsule().stroke(Color(.separator), lineWidth: isOn ? 0 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
