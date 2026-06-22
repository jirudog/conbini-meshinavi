import Foundation

/// 目的設定（複数選択）
enum UserGoal: String, Codable, CaseIterable, Identifiable {
    case triglyceride   // 中性脂肪が気になる
    case bloodSugar     // 血糖値が気になる
    case waist          // 腹囲が気になる
    case fat            // 脂質を控えたい
    case sweet          // 甘いものを減らしたい
    case salt           // 塩分も気になる
    case driver         // 運転中でも食べやすいものを選びたい
    case conbini        // コンビニ食を改善したい

    var id: String { rawValue }

    var label: String {
        switch self {
        case .triglyceride: return "中性脂肪が気になる"
        case .bloodSugar: return "血糖値が気になる"
        case .waist: return "腹囲が気になる"
        case .fat: return "脂質を控えたい"
        case .sweet: return "甘いものを減らしたい"
        case .salt: return "塩分も気になる"
        case .driver: return "運転中でも食べやすいものを選びたい"
        case .conbini: return "コンビニ食を改善したい"
        }
    }

    var systemImage: String {
        switch self {
        case .triglyceride: return "drop.triangle"
        case .bloodSugar: return "waveform.path.ecg"
        case .waist: return "figure.walk"
        case .fat: return "circle.hexagongrid"
        case .sweet: return "cube"
        case .salt: return "aqi.medium"
        case .driver: return "steeringwheel"
        case .conbini: return "bag"
        }
    }
}
