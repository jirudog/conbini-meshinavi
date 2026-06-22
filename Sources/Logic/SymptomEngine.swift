import Foundation

/// 症状（目的）に合わせて「食べていい食材」「控えたい食材」を提案するエンジン。
/// 食品マスタのスコアから算出するため、食材を増やしても自動的に提案へ反映される。
struct SymptomEngine {
    let foods: [FoodItem]

    /// 症状ごとのおすすめ食材（カテゴリ順・適性順）
    func recommended(for goal: UserGoal) -> [FoodItem] {
        foods
            .filter { isRecommended($0, for: goal) }
            .sorted { lhs, rhs in
                if lhs.category != rhs.category { return lhs.category.sortIndex < rhs.category.sortIndex }
                return suitability(lhs, goal) > suitability(rhs, goal)
            }
    }

    /// 症状ごとの控えたい食材
    func toAvoid(for goal: UserGoal) -> [FoodItem] {
        foods
            .filter { isAvoid($0, for: goal) }
            .sorted { suitability($0, goal) < suitability($1, goal) }
    }

    /// その症状向けのおすすめ理由
    func reason(_ food: FoodItem, for goal: UserGoal) -> String {
        var strengths: [String] = []
        if food.sugarRisk == 0 { strengths.append("糖質が少なく") }
        else if food.sugarRisk <= 1 { strengths.append("糖質控えめで") }
        if goal == .fat || goal == .triglyceride, food.fatRisk <= 1 { strengths.append("脂質も控えめで") }
        if goal == .salt, food.saltRisk <= 1 { strengths.append("塩分が少なく") }
        if food.healthScore >= 3 { strengths.append("栄養がとりやすく") }
        let head = strengths.isEmpty ? "" : strengths.joined(separator: "、") + "、"
        return head + goalRecommendTail(goal)
    }

    /// 控えたい理由
    func avoidReason(_ food: FoodItem, for goal: UserGoal) -> String {
        switch goal {
        case .bloodSugar, .sweet: return "糖質や甘さが多めなので、量や頻度に気をつけたい食材です。"
        case .triglyceride, .waist: return "糖質・脂質が多めなので、控えめにしたい食材です。"
        case .fat: return "脂質が多めなので、控えめにしたい食材です。"
        case .salt: return "塩分が多めなので、控えめにしたい食材です。"
        case .driver: return "甘さや脂質が多く、運転中の習慣にはしたくない食材です。"
        case .conbini: return "糖質・脂質が重なりやすいので、回数を減らしたい食材です。"
        }
    }

    /// 症状向けの一言アドバイス
    func tip(for goal: UserGoal) -> String {
        switch goal {
        case .triglyceride:
            return "甘い飲み物・菓子パン・揚げ物・丼ものを減らし、たんぱく質と野菜・海藻・きのこを足すのが基本です。魚の油は良い面がありますが、油全体を増やしすぎないようにします。"
        case .bloodSugar:
            return "甘い飲み物と菓子パンをまず見直し、主食は量を決めて（おにぎりは基本1個）、たんぱく質と野菜を先に食べるのがおすすめです。"
        case .waist:
            return "極端に抜くと反動が出やすいので、主食は控えめにしつつ、たんぱく質と野菜で満足感を出すのが続けやすいです。"
        case .fat:
            return "揚げ物・脂身の多い肉・マヨ系を控え、魚・鶏むね・豆腐・卵などの低脂質のたんぱく質を選ぶのがおすすめです。"
        case .sweet:
            return "甘い味に慣れ続けないことが大切です。無糖の飲み物に変え、間食は無糖ヨーグルトやゼロカロリーゼリー、ナッツ少量などに置き換えます。"
        case .salt:
            return "汁物やスープを飲み切らない、加工肉や味付き惣菜を控える、レモンや酢・こしょうで味付けを工夫するのがおすすめです。"
        case .driver:
            return "運転中は手軽さと食べやすさが大切です。ゆで卵・素焼きナッツ少量・無糖の飲み物などを選び、甘い間食やエナジードリンクは控えめにします。"
        case .conbini:
            return "主食を控えめにして、たんぱく質（サラダチキン・ゆで卵・サバ缶など）と野菜・海藻を足すだけで、コンビニ食はかなり改善できます。"
        }
    }

    // MARK: - 判定の内部ロジック

    private func isRecommended(_ f: FoodItem, for goal: UserGoal) -> Bool {
        guard f.defaultRating <= .ok else { return false }
        guard primaryRisk(f, goal) <= 1 else { return false }
        return suitability(f, goal) >= 1.2
    }

    private func isAvoid(_ f: FoodItem, for goal: UserGoal) -> Bool {
        primaryRisk(f, goal) >= 3 || suitability(f, goal) <= -1.5
    }

    /// その症状で最も重視するリスク値
    private func primaryRisk(_ f: FoodItem, _ g: UserGoal) -> Int {
        switch g {
        case .triglyceride: return max(f.sugarRisk, f.fatRisk)
        case .bloodSugar: return f.sugarRisk
        case .waist: return max(f.sugarRisk, f.fatRisk)
        case .fat: return f.fatRisk
        case .sweet: return max(f.snackRisk, f.sugarRisk)
        case .salt: return f.saltRisk
        case .driver: return f.snackRisk
        case .conbini: return f.defaultRating.value
        }
    }

    /// その症状での適性スコア（高いほどおすすめ）
    private func suitability(_ f: FoodItem, _ g: UserGoal) -> Double {
        let good = Double(f.healthScore)
        switch g {
        case .triglyceride: return good - Double(f.sugarRisk) * 0.9 - Double(f.fatRisk) * 0.8
        case .bloodSugar: return good - Double(f.sugarRisk) * 1.4 - Double(f.snackRisk) * 0.4
        case .waist: return good + Double(f.satietyScore) * 0.2 - Double(f.sugarRisk) * 0.8 - Double(f.fatRisk) * 0.8
        case .fat: return good - Double(f.fatRisk) * 1.5
        case .sweet: return good - Double(f.snackRisk) * 1.1 - Double(f.sugarRisk) * 0.7
        case .salt: return good - Double(f.saltRisk) * 1.5
        case .driver: return Double(f.convenienceScore) * 0.8 + good * 0.5 - Double(f.snackRisk) - Double(f.fatRisk) * 0.4
        case .conbini: return good * 0.8 + Double(f.convenienceScore) * 0.6 - Double(f.defaultRating.value) * 0.8
        }
    }

    private func goalRecommendTail(_ g: UserGoal) -> String {
        switch g {
        case .triglyceride: return "中性脂肪が気になる人に取り入れやすい食材です。"
        case .bloodSugar: return "血糖値が気になる人に取り入れやすい食材です。"
        case .waist: return "腹囲が気になる人に取り入れやすい食材です。"
        case .fat: return "脂質を控えたい人に向いた食材です。"
        case .sweet: return "甘いものを減らしたいときに向いた食材です。"
        case .salt: return "塩分が気になる人に取り入れやすい食材です。"
        case .driver: return "運転中でも食べやすい食材です。"
        case .conbini: return "コンビニ食の改善に使いやすい食材です。"
        }
    }
}

private extension FoodCategory {
    var sortIndex: Int {
        switch self {
        case .staple: return 0
        case .main: return 1
        case .side: return 2
        case .fruit: return 3
        case .drink: return 4
        case .snack: return 5
        case .dressing: return 6
        }
    }
}
