import Foundation

/// 食品の組み合わせ判定結果
struct JudgmentResult {
    let rating: Rating
    let reason: String
    let cautions: [String]
    let replacements: [FoodItem]
}

/// 判定ロジック。
/// 1) 強制ルール（特定の組み合わせは点数に関係なく注意/避けたい）
/// 2) スコア方式（各食品のリスク/健康スコアを合算）
/// の悪い方を採用する。ルールはハードコードしすぎず、idの集合で表現する。
struct JudgmentEngine {
    let foodsById: [String: FoodItem]

    init(foods: [FoodItem]) {
        var dict: [String: FoodItem] = [:]
        for f in foods { dict[f.id] = f }
        self.foodsById = dict
    }

    // MARK: - 強制ルール用の食品グループ

    /// 加糖飲料
    private let sugaryDrinks: Set<String> = [
        "sweet_can_coffee", "redbull", "juice", "sportsdrink", "sweet_latte", "fruit_juice"
    ]
    /// 甘い間食・スナック
    private let sweetSnacks: Set<String> = [
        "icecream", "chocolate", "choco_snack", "donut", "cake", "cream_puff", "cookie", "potatochips", "kashipan"
    ]
    /// ごはん系主食
    private let riceStaples: Set<String> = [
        "onigiri1", "onigiri2", "mochimugi", "zakkoku", "sake_onigiri", "ume_onigiri", "natto_maki"
    ]

    // MARK: - 判定

    func judge(selectedIds: [String]) -> JudgmentResult? {
        let ids = Array(Set(selectedIds))
        let foods = ids.compactMap { foodsById[$0] }
        guard !foods.isEmpty else { return nil }
        let idSet = Set(ids)

        // 1) スコア方式
        let scoreRating = scoreBasedRating(foods: foods)

        // 2) 強制ルール
        let forced = forcedRule(idSet: idSet)

        // 悪い方を採用
        var finalRating = scoreRating
        var reason: String
        if let forced, forced.rating.value >= scoreRating.value {
            finalRating = forced.rating
            reason = forced.reason
        } else {
            reason = scoreReason(rating: finalRating, foods: foods)
        }

        // 注意点を集約
        var cautions: [String] = []
        if let forced, finalRating == forced.rating { cautions.append(contentsOf: forced.cautions) }
        for f in foods.sorted(by: { $0.defaultRating > $1.defaultRating }) {
            if let c = f.caution, !cautions.contains(c) { cautions.append(c) }
        }

        // 置き換え案: 注意/避けたい食品の置き換え候補を集める
        var replacementIds: [String] = []
        for f in foods where f.defaultRating >= .caution {
            for rid in f.replacementIds where !replacementIds.contains(rid) {
                replacementIds.append(rid)
            }
        }
        let replacements = replacementIds.compactMap { foodsById[$0] }

        return JudgmentResult(rating: finalRating, reason: reason, cautions: cautions, replacements: replacements)
    }

    // MARK: - スコア方式

    private func scoreBasedRating(foods: [FoodItem]) -> Rating {
        let n = Double(foods.count)
        let avgDefault = Double(foods.map { $0.defaultRating.value }.reduce(0, +)) / n
        let maxDefault = Double(foods.map { $0.defaultRating.value }.max() ?? 0)
        let avgSugar = Double(foods.map { $0.sugarRisk }.reduce(0, +)) / n
        let avgFat = Double(foods.map { $0.fatRisk }.reduce(0, +)) / n
        let avgSalt = Double(foods.map { $0.saltRisk }.reduce(0, +)) / n
        let avgSnack = Double(foods.map { $0.snackRisk }.reduce(0, +)) / n
        let avgHealth = Double(foods.map { $0.healthScore }.reduce(0, +)) / n

        var score = 0.55 * avgDefault + 0.45 * maxDefault
        score += (avgSugar - 1.2) * 0.30
        score += (avgFat - 1.2) * 0.15
        score += (avgSnack - 1.0) * 0.20
        score += (avgSalt - 1.5) * 0.08
        score -= (avgHealth - 1.5) * 0.30

        switch score {
        case ..<0.7: return .recommend
        case ..<1.5: return .ok
        case ..<2.4: return .caution
        default: return .avoid
        }
    }

    private func scoreReason(rating: Rating, foods: [FoodItem]) -> String {
        switch rating {
        case .recommend:
            return "糖質に偏らず、たんぱく質や野菜も取り入れやすい組み合わせです。コンビニ食の改善に向いています。"
        case .ok:
            return "大きな問題はありませんが、量とバランスに少し気をつけると、より良い選択になります。"
        case .caution:
            let risk = dominantRiskLabel(foods: foods)
            return "\(risk)が多めの組み合わせです。量や頻度に気をつけると安心です。"
        case .avoid:
            return "糖質や脂質が重なりやすく、血糖値や中性脂肪が気になる人には負担が大きくなりやすい組み合わせです。"
        }
    }

    private func dominantRiskLabel(foods: [FoodItem]) -> String {
        let sugar = foods.map { $0.sugarRisk }.reduce(0, +)
        let fat = foods.map { $0.fatRisk }.reduce(0, +)
        let salt = foods.map { $0.saltRisk }.reduce(0, +)
        let pairs: [(String, Int)] = [("糖質", sugar), ("脂質", fat), ("塩分", salt)]
        return pairs.max(by: { $0.1 < $1.1 })?.0 ?? "糖質"
    }

    // MARK: - 強制ルール

    private struct ForcedOutcome {
        let rating: Rating
        let reason: String
        let cautions: [String]
    }

    private func forcedRule(idSet: Set<String>) -> ForcedOutcome? {
        func has(_ id: String) -> Bool { idSet.contains(id) }
        func hasAny(_ set: Set<String>) -> Bool { !idSet.isDisjoint(with: set) }
        func count(_ set: Set<String>) -> Int { idSet.intersection(set).count }

        var outcomes: [ForcedOutcome] = []

        // 菓子パン＋加糖飲料 / 菓子パン＋普通のレッドブル
        if has("kashipan") && hasAny(sugaryDrinks) {
            outcomes.append(.init(
                rating: .avoid,
                reason: "菓子パンと甘い飲み物の組み合わせは、糖質が重なりやすく、血糖値や中性脂肪が気になる人には負担が大きくなりやすい組み合わせです。",
                cautions: ["主食はおにぎり1個に、飲み物は無糖のお茶やコーヒーに置き換えるのがおすすめです。"]))
        }
        // 菓子パン2個以上相当（菓子パン＋他の甘いパン/間食）
        if has("kashipan") && count(sweetSnacks) >= 2 {
            outcomes.append(.init(
                rating: .avoid,
                reason: "甘いパンや甘い間食が重なっており、糖質・脂質ともに多くなりやすい組み合わせです。",
                cautions: ["まずは主食をおにぎり1個にして、たんぱく質を足す形がおすすめです。"]))
        }
        // カップ麺＋おにぎり2個
        if has("cupmen") && has("onigiri2") {
            outcomes.append(.init(
                rating: .avoid,
                reason: "カップ麺とおにぎり2個は糖質と塩分が多くなりやすい組み合わせです。",
                cautions: ["おにぎりは1個にして、海藻サラダやゆで卵を足すとバランスが取りやすいです。"]))
        }
        // カップ麺＋菓子パン
        if has("cupmen") && has("kashipan") {
            outcomes.append(.init(
                rating: .avoid,
                reason: "カップ麺と菓子パンは、糖質・脂質・塩分が重なりやすい組み合わせです。",
                cautions: ["どちらかをおにぎり1個＋たんぱく質に置き換えるのがおすすめです。"]))
        }
        // ラーメン＋ごはん
        if has("ramen") && hasAny(riceStaples) {
            outcomes.append(.init(
                rating: .avoid,
                reason: "ラーメンとごはんは糖質が重なりやすい組み合わせです。",
                cautions: ["ごはんは控えめにし、つゆは飲み切らないのがおすすめです。"]))
        }
        // カツ丼＋甘い飲み物 / カツ丼＋普通のレッドブル
        if has("katsudon") && hasAny(sugaryDrinks) {
            outcomes.append(.init(
                rating: .avoid,
                reason: "カツ丼と甘い飲み物は、糖質と脂質が重なりやすい組み合わせです。",
                cautions: ["飲み物を無糖のお茶やコーヒーに置き換えるだけでも負担が減ります。"]))
        }
        // アイス＋チョコ＋加糖飲料
        if has("icecream") && (has("chocolate") || has("choco_snack")) && hasAny(sugaryDrinks) {
            outcomes.append(.init(
                rating: .avoid,
                reason: "甘い間食と甘い飲み物が重なり、糖質がかなり多くなりやすい組み合わせです。",
                cautions: ["無糖ヨーグルトやゼロカロリー寒天ゼリー、無糖炭酸水への置き換えがおすすめです。"]))
        }
        // 唐揚げ弁当＋普通のレッドブル
        if has("karaage") && has("redbull") {
            outcomes.append(.init(
                rating: .avoid,
                reason: "揚げ物と甘いエナジードリンクは、脂質と糖質が重なりやすい組み合わせです。",
                cautions: ["飲み物は糖質ゼロタイプやお茶に置き換えるのがおすすめです。"]))
        }
        // 甘い缶コーヒー＋甘い間食
        if has("sweet_can_coffee") && count(sweetSnacks) >= 1 {
            outcomes.append(.init(
                rating: .caution,
                reason: "甘い飲み物と甘い間食が重なっており、糖質が多くなりやすい組み合わせです。",
                cautions: ["飲み物を無糖に変えるだけでも糖質をかなり減らせます。"]))
        }

        // 最も悪い結果を返す
        return outcomes.max(by: { $0.rating.value < $1.rating.value })
    }
}
