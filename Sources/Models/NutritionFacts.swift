import Foundation

/// 栄養成分表示から読み取った値。読み取れた項目のみ非nil。
struct NutritionFacts: Equatable {
    var energy: Double?       // エネルギー kcal
    var protein: Double?      // たんぱく質 g
    var fat: Double?          // 脂質 g
    var saturatedFat: Double? // 飽和脂肪酸 g
    var carbs: Double?        // 炭水化物 g
    var sugar: Double?        // 糖質 g
    var fiber: Double?        // 食物繊維 g
    var salt: Double?         // 食塩相当量 g
    var sodiumMg: Double?     // ナトリウム mg
    var servingText: String?  // "1食(78g)あたり" など

    var isEmpty: Bool {
        energy == nil && protein == nil && fat == nil && carbs == nil &&
        sugar == nil && salt == nil && sodiumMg == nil
    }

    /// 判定に使う糖質（糖質が無ければ炭水化物で代用）
    var effectiveSugar: Double? { sugar ?? carbs }

    /// 判定に使う食塩相当量（無ければナトリウムから換算: 食塩相当量(g)=ナトリウム(mg)×2.54/1000）
    var effectiveSalt: Double? {
        if let salt { return salt }
        if let sodiumMg { return sodiumMg * 2.54 / 1000 }
        return nil
    }
}
