import Foundation

/// 食品カテゴリ
enum FoodCategory: String, Codable, CaseIterable, Identifiable {
    case staple    // 主食
    case main      // 主菜
    case side      // 副菜
    case fruit     // 果物
    case drink     // 飲み物
    case snack     // 間食
    case dressing  // ドレッシング・調味料

    var id: String { rawValue }

    var label: String {
        switch self {
        case .staple: return "主食"
        case .main: return "主菜"
        case .side: return "副菜・野菜"
        case .fruit: return "果物"
        case .drink: return "飲み物"
        case .snack: return "間食"
        case .dressing: return "ドレッシング・調味料"
        }
    }

    var systemImage: String {
        switch self {
        case .staple: return "fork.knife"
        case .main: return "fish"
        case .side: return "leaf"
        case .fruit: return "applelogo"
        case .drink: return "cup.and.saucer"
        case .snack: return "birthday.cake"
        case .dressing: return "drop"
        }
    }
}

/// どこで買える/食べられるか（コンビニ中心か、一般食材か）
enum FoodSource: String, Codable {
    case conbini    // コンビニで買いやすい
    case supermarket // スーパー中心
    case general    // 一般的な食材（自炊・外食含む）

    var label: String {
        switch self {
        case .conbini: return "コンビニ"
        case .supermarket: return "スーパー"
        case .general: return "一般食材"
        }
    }
}

/// 食品マスタの1件。スコアは0〜3を基本とする（健康・満足度は高いほど良い、リスクは高いほど悪い）。
struct FoodItem: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let category: FoodCategory
    let defaultRating: Rating

    let healthScore: Int        // 健康に良い度 0..3（高いほど良い）
    let sugarRisk: Int          // 糖質リスク 0..3
    let fatRisk: Int            // 脂質リスク 0..3
    let saltRisk: Int           // 塩分リスク 0..3
    let satietyScore: Int       // 満足/腹持ち 0..3
    let convenienceScore: Int   // 手軽さ 0..3
    let snackRisk: Int          // 間食的な甘さ・食べすぎリスク 0..3
    let mealBalanceScore: Int   // 食事バランス寄与 0..3

    let description: String     // 食品の説明コメント
    let caution: String?        // 注意点
    let replacementIds: [String] // 置き換え候補のFoodItem id

    /// 入手しやすい場所（省略時は既存のコンビニ食として扱う）
    let source: FoodSource?
    var foodSource: FoodSource { source ?? .conbini }

    static func == (lhs: FoodItem, rhs: FoodItem) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
