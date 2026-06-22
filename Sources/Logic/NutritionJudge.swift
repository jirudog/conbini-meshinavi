import Foundation

struct NutritionVerdict {
    let rating: Rating
    let reason: String
    let advice: String
    /// 強調表示する指標（多め/控えめ）
    let highlights: [String]
}

/// 栄養成分の数値（1食/1包装あたり想定）から4段階判定する。
/// このアプリの関心（糖質・脂質・塩分）を重視して評価する。診断ではなく食事選択の目安。
enum NutritionJudge {

    static func judge(_ f: NutritionFacts) -> NutritionVerdict? {
        guard !f.isEmpty else { return nil }

        let sugar = f.effectiveSugar
        let fat = f.fat
        let salt = f.effectiveSalt
        let energy = f.energy
        let protein = f.protein

        let sugarLv = level(sugar, thresholds: [10, 22, 38])
        let fatLv = level(fat, thresholds: [4, 11, 20])
        let saltLv = level(salt, thresholds: [0.5, 1.3, 2.3])
        let energyLv = level(energy, thresholds: [130, 320, 500])

        // たんぱく質が多いと少し加点（良い方向）
        var proteinBonus = 0.0
        if let p = protein { proteinBonus = p >= 15 ? 0.8 : (p >= 8 ? 0.4 : 0) }

        let score =
            Double(sugarLv) * 1.2 +
            Double(fatLv) * 1.0 +
            Double(saltLv) * 0.7 +
            Double(energyLv) * 0.5 -
            proteinBonus

        let rating: Rating
        switch score {
        case ..<1.8: rating = .recommend
        case ..<3.6: rating = .ok
        case ..<5.6: rating = .caution
        default: rating = .avoid
        }

        var highs: [String] = []
        if sugarLv >= 2 { highs.append("糖質が多め") }
        if fatLv >= 2 { highs.append("脂質が多め") }
        if saltLv >= 2 { highs.append("塩分が多め") }
        if energyLv >= 3 { highs.append("カロリー高め") }
        var lows: [String] = []
        if sugarLv == 0 { lows.append("糖質控えめ") }
        if fatLv == 0 { lows.append("脂質控えめ") }
        if saltLv == 0 { lows.append("塩分控えめ") }
        if let p = protein, p >= 10 { lows.append("たんぱく質しっかり") }

        let highlights = highs + lows

        return NutritionVerdict(
            rating: rating,
            reason: reason(rating: rating, highs: highs),
            advice: advice(rating: rating, sugarLv: sugarLv, fatLv: fatLv, saltLv: saltLv, hasProtein: (protein ?? 0) >= 8),
            highlights: highlights
        )
    }

    /// thresholds = [lv1上限, lv2上限, lv3上限]。値が無ければ中間(1)扱い。
    private static func level(_ value: Double?, thresholds: [Double]) -> Int {
        guard let v = value else { return 1 }
        if v <= thresholds[0] { return 0 }
        if v <= thresholds[1] { return 1 }
        if v <= thresholds[2] { return 2 }
        return 3
    }

    private static func reason(rating: Rating, highs: [String]) -> String {
        switch rating {
        case .recommend:
            return "糖質・脂質・塩分とも控えめで、選びやすい栄養バランスです。"
        case .ok:
            return highs.isEmpty
                ? "大きな問題はありません。量とバランスに少し気をつければより良い選択です。"
                : "\(highs.joined(separator: "・"))ですが、許容範囲です。量に気をつけましょう。"
        case .caution:
            return "\(highs.joined(separator: "・"))の組み合わせです。量や頻度に気をつけたい栄養バランスです。"
        case .avoid:
            return "\(highs.joined(separator: "・"))で、血糖値や中性脂肪が気になる人には負担が大きくなりやすい栄養バランスです。"
        }
    }

    private static func advice(rating: Rating, sugarLv: Int, fatLv: Int, saltLv: Int, hasProtein: Bool) -> String {
        if rating == .recommend {
            return "このまま選んで大丈夫です。野菜やたんぱく質と合わせるとさらに良いです。"
        }
        var tips: [String] = []
        if sugarLv >= 2 { tips.append("主食や甘い飲み物の量を控え、たんぱく質・野菜と一緒に") }
        if fatLv >= 2 { tips.append("揚げ物・脂質の多い商品は頻度を下げる") }
        if saltLv >= 2 { tips.append("汁物やスープは飲み切らない") }
        if !hasProtein { tips.append("ゆで卵やサラダチキンなどたんぱく質を足す") }
        if tips.isEmpty { tips.append("量と頻度に気をつける") }
        return tips.joined(separator: "／")
    }
}
