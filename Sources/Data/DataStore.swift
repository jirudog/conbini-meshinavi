import Foundation

/// バンドルされたJSONから食品マスタ・おすすめセット・置き換えルールを読み込む。
/// データはJSONで管理し、後から編集しやすくしている。
final class DataStore {
    static let shared = DataStore()

    let foods: [FoodItem]
    let mealSets: [MealSet]
    let replacements: [ReplacementRule]
    private let foodsById: [String: FoodItem]
    let engine: JudgmentEngine
    let symptomEngine: SymptomEngine

    private init() {
        let foods: [FoodItem] = DataStore.load("foods.json")
        let mealSets: [MealSet] = DataStore.load("mealsets.json")
        let replacements: [ReplacementRule] = DataStore.load("replacements.json")
        self.foods = foods
        self.mealSets = mealSets
        self.replacements = replacements
        var dict: [String: FoodItem] = [:]
        for f in foods { dict[f.id] = f }
        self.foodsById = dict
        self.engine = JudgmentEngine(foods: foods)
        self.symptomEngine = SymptomEngine(foods: foods)
    }

    func food(_ id: String) -> FoodItem? { foodsById[id] }

    func foods(_ ids: [String]) -> [FoodItem] { ids.compactMap { foodsById[$0] } }

    func foods(in category: FoodCategory) -> [FoodItem] {
        foods.filter { $0.category == category }
    }

    /// 商品名のあいまい検索（部分一致）。店頭での素早い追加用。
    func search(_ query: String) -> [FoodItem] {
        let q = DataStore.normalizeName(query)
        guard !q.isEmpty else { return [] }
        return foods.filter { DataStore.normalizeName($0.name).contains(q) }
    }

    /// 自由入力の商品名から、最も近いマスタ食品を推定する（例: "コク旨味噌ラーメン" → ラーメン）。
    /// 入力に含まれる食品名のうち最も長いものを採用する。
    func resolveFood(text: String) -> FoodItem? {
        let input = DataStore.normalizeName(text)
        guard !input.isEmpty else { return nil }
        var best: FoodItem?
        var bestLen = 0
        for f in foods {
            let n = DataStore.normalizeName(f.name)
            guard n.count >= 2 else { continue }
            if input.contains(n) && n.count > bestLen {
                best = f
                bestLen = n.count
            }
        }
        return best
    }

    static func normalizeName(_ s: String) -> String {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return half.lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
    }

    func mealSets(for scene: MealScene) -> [MealSet] {
        mealSets.filter { $0.scene == scene }
    }

    func judge(_ ids: [String]) -> JudgmentResult? {
        engine.judge(selectedIds: ids)
    }

    private static func load<T: Decodable>(_ filename: String) -> T {
        guard let url = Bundle.main.url(forResource: filename, withExtension: nil) else {
            fatalError("データファイルが見つかりません: \(filename)")
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            fatalError("\(filename) の読み込みに失敗しました: \(error)")
        }
    }
}
