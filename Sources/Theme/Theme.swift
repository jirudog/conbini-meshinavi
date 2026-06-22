import SwiftUI

/// 30〜60代男性・運転/外回りの人が車内や屋外でも見やすいことを重視した配色とサイズ。
enum Theme {
    static let background = Color(red: 0.97, green: 0.97, blue: 0.95)
    static let card = Color(.secondarySystemBackground)
    static let accent = Color(red: 0.18, green: 0.55, blue: 0.40) // 親しみやすい緑（医療っぽくしすぎない）
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary

    static let corner: CGFloat = 16
}

/// 判定バッジ（色だけに依存せず、必ず文字でも判定を出す）
struct RatingBadge: View {
    let rating: Rating
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: rating.systemImage)
            Text(rating.label)
                .fontWeight(.bold)
        }
        .font(compact ? .subheadline : .headline)
        .foregroundStyle(.white)
        .padding(.horizontal, compact ? 10 : 14)
        .padding(.vertical, compact ? 6 : 9)
        .background(rating.color, in: Capsule())
        .accessibilityLabel("判定: \(rating.label)")
    }
}

/// 大きめのメニューボタン（片手で押しやすい）
struct BigMenuButton: View {
    let title: String
    let systemImage: String
    var tint: Color = Theme.accent
    var showProBadge: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title2)
                .frame(width: 34)
                .foregroundStyle(tint)
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            if showProBadge { ProBadge() }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.body.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
    }
}

/// 有料版バッジ
struct ProBadge: View {
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "crown.fill").font(.system(size: 9))
            Text("PRO").font(.system(size: 11, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Color(red: 0.85, green: 0.6, blue: 0.1), in: Capsule())
    }
}

extension View {
    /// 大きい文字設定が有効なときに最小サイズを底上げする
    func appDynamicText(_ enabled: Bool) -> some View {
        self.dynamicTypeSize(enabled ? .accessibility1 : .large)
    }
}
