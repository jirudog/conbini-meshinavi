import Foundation

/// おすすめが表示されるシーン
enum MealScene: String, Codable, CaseIterable, Identifiable {
    case morning   // 朝コンビニ
    case lunch     // 昼コンビニ
    case snack     // 間食
    case drink     // 飲み物
    case supermarket // スーパーで買う
    case eatingOut // 外食

    var id: String { rawValue }

    var label: String {
        switch self {
        case .morning: return "朝コンビニ"
        case .lunch: return "昼コンビニ"
        case .snack: return "間食"
        case .drink: return "飲み物"
        case .supermarket: return "スーパーで買う"
        case .eatingOut: return "外食"
        }
    }

    var systemImage: String {
        switch self {
        case .morning: return "sunrise"
        case .lunch: return "sun.max"
        case .snack: return "takeoutbag.and.cup.and.straw"
        case .drink: return "cup.and.saucer"
        case .supermarket: return "cart"
        case .eatingOut: return "storefront"
        }
    }
}

/// シーン別おすすめセット
struct MealSet: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let scene: MealScene
    let rating: Rating
    let foodItemIds: [String]
    let description: String
    let caution: String?
    let replacementPoint: String?
}
