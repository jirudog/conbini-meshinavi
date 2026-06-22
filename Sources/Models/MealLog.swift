import Foundation

/// 食事の区分
enum MealType: String, Codable, CaseIterable, Identifiable {
    case breakfast // 朝
    case lunch     // 昼
    case dinner    // 夜
    case snack     // 間食
    case drink     // 飲み物

    var id: String { rawValue }

    var label: String {
        switch self {
        case .breakfast: return "朝"
        case .lunch: return "昼"
        case .dinner: return "夜"
        case .snack: return "間食"
        case .drink: return "飲み物"
        }
    }

    var systemImage: String {
        switch self {
        case .breakfast: return "sunrise"
        case .lunch: return "sun.max"
        case .dinner: return "moon.stars"
        case .snack: return "takeoutbag.and.cup.and.straw"
        case .drink: return "cup.and.saucer"
        }
    }

    /// 並び順
    var order: Int {
        switch self {
        case .breakfast: return 0
        case .lunch: return 1
        case .dinner: return 2
        case .snack: return 3
        case .drink: return 4
        }
    }
}

/// 1回の食事の記録。マスタの食品idと、マスタにない食品の自由入力テキストの両方を持てる。
struct MealLog: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var date: Date              // 記録日（その日の0時に正規化して保存）
    var mealType: MealType
    var foodItemIds: [String]   // 食品マスタのid
    var freeTextItems: [String] // マスタにない食品の自由入力
    var memo: String = ""
    var createdAt: Date = Date()
}
