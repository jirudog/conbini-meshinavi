import SwiftUI

/// 4段階の判定。スコアが高いほど「避けたい」方向。
enum Rating: String, Codable, CaseIterable, Comparable, Identifiable {
    case recommend // おすすめ
    case ok        // まあOK
    case caution   // 量に注意
    case avoid     // 今日は避けたい

    var id: String { rawValue }

    /// 数値が大きいほど好ましくない
    var value: Int {
        switch self {
        case .recommend: return 0
        case .ok: return 1
        case .caution: return 2
        case .avoid: return 3
        }
    }

    var label: String {
        switch self {
        case .recommend: return "おすすめ"
        case .ok: return "まあOK"
        case .caution: return "量に注意"
        case .avoid: return "今日は避けたい"
        }
    }

    /// 色だけに依存しないよう、文字ラベルと併用する前提の色
    var color: Color {
        switch self {
        case .recommend: return Color(red: 0.18, green: 0.62, blue: 0.34) // 緑
        case .ok: return Color(red: 0.16, green: 0.49, blue: 0.83)        // 青
        case .caution: return Color(red: 0.90, green: 0.60, blue: 0.07)   // 黄〜オレンジ
        case .avoid: return Color(red: 0.82, green: 0.24, blue: 0.22)     // 赤
        }
    }

    var systemImage: String {
        switch self {
        case .recommend: return "checkmark.circle.fill"
        case .ok: return "hand.thumbsup.fill"
        case .caution: return "exclamationmark.triangle.fill"
        case .avoid: return "xmark.octagon.fill"
        }
    }

    static func < (lhs: Rating, rhs: Rating) -> Bool {
        lhs.value < rhs.value
    }
}
