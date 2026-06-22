import Foundation

/// OCRで読み取った内容から健診の数値を抽出した結果。
struct ScannedHealthData {
    var values: [HealthMetric: Double] = [:]
    var bloodPressure: String?
    /// マッピング対象外の検査項目（AST/ALT/尿酸/総コレステロール等）も丸ごと保持する
    var items: [HealthItem] = []
    /// 取り込めた項目名（確認画面の表示用）
    var foundLabels: [String] = []

    var isEmpty: Bool { values.isEmpty && bloodPressure == nil && items.isEmpty }

    /// 取り込み結果を HealthMemo に反映する
    func toMemo() -> HealthMemo {
        var m = HealthMemo()
        func put(_ metric: HealthMetric, _ assign: (Double) -> Void) {
            if let v = values[metric] { assign(v) }
        }
        put(.triglyceride) { m.triglyceride = ScannedHealthData.format($0) }
        put(.hba1c) { m.hba1c = ScannedHealthData.format($0) }
        put(.fastingGlucose) { m.fastingGlucose = ScannedHealthData.format($0) }
        put(.ldl) { m.ldl = ScannedHealthData.format($0) }
        put(.hdl) { m.hdl = ScannedHealthData.format($0) }
        put(.weight) { m.weight = ScannedHealthData.format($0) }
        put(.waist) { m.waist = ScannedHealthData.format($0) }
        if let bp = bloodPressure { m.bloodPressure = bp }
        m.items = items
        m.memo = "スクショ/写真から取り込み（内容を確認してください）"
        return m
    }

    static func format(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}

/// OCRテキストから血液検査・健診の数値を推定するパーサ。
/// 既知8項目は型付きフィールドへ、それ以外の「ラベル＋数値」行はすべて items に取り込む。
enum HealthScanParser {

    private struct Spec {
        let metric: HealthMetric
        let label: String
        let keywords: [String]
        let range: ClosedRange<Double>
    }

    private static let specs: [Spec] = [
        Spec(metric: .triglyceride, label: "中性脂肪", keywords: ["中性脂肪", "トリグリセリド", "TG"], range: 10...2000),
        Spec(metric: .hba1c, label: "HbA1c", keywords: ["HBA1C", "ヘモグロビンA1C", "A1C"], range: 3...20),
        Spec(metric: .fastingGlucose, label: "空腹時血糖", keywords: ["空腹時血糖", "血糖", "グルコース", "GLU", "FPG"], range: 40...600),
        Spec(metric: .ldl, label: "LDL", keywords: ["LDL"], range: 20...400),
        Spec(metric: .hdl, label: "HDL", keywords: ["HDL"], range: 10...200),
        Spec(metric: .weight, label: "体重", keywords: ["体重"], range: 25...250),
        Spec(metric: .waist, label: "腹囲", keywords: ["腹囲", "ウエスト", "ウェスト"], range: 40...200)
    ]

    /// ラベル扱いしない（見出し・氏名・日付など）行頭語
    private static let skipKeywords = [
        "検査項目", "結果", "単位", "基準値", "項目", "氏名", "検査日", "日付", "採血", "受診",
        "年月日", "RESULT", "VALUE", "UNIT", "REFERENCE", "NAME", "DATE", "判定", "コメント"
    ]

    // MARK: - 入口

    /// 位置情報付きブロックから解析（表組み対応・推奨）。
    static func parse(blocks: [TextBlock]) -> ScannedHealthData {
        let rows = groupRows(blocks).map { row in
            row.sorted { $0.minX < $1.minX }.map { $0.text }
        }
        return parse(rows: rows)
    }

    /// 行配列から解析（テスト・互換用。各行をスペースでトークン分割）。
    static func parse(lines: [String]) -> ScannedHealthData {
        parse(rows: lines.map { splitTokens($0) })
    }

    // MARK: - 中核

    private static func parse(rows: [[String]]) -> ScannedHealthData {
        var data = ScannedHealthData()
        var used = Set<HealthMetric>()

        for tokens in rows where !tokens.isEmpty {
            let norm = tokens.map { normalize($0) }

            // 1) 血圧（"132/86" のトークン）
            if data.bloodPressure == nil, let bp = bloodPressure(in: norm) {
                data.bloodPressure = bp
                data.foundLabels.append("血圧")
                continue
            }

            // 2) 既知の8項目
            if let hit = matchKnown(norm: norm), !used.contains(hit.metric) {
                data.values[hit.metric] = hit.value
                used.insert(hit.metric)
                data.foundLabels.append(hit.label)
                continue
            }

            // 3) それ以外の「ラベル＋数値」行をすべて取り込む
            if data.items.count < 40, let item = genericItem(tokens: tokens, norm: norm) {
                data.items.append(item)
            }
        }
        return data
    }

    // MARK: - 既知項目

    private static func matchKnown(norm: [String]) -> (metric: HealthMetric, value: Double, label: String)? {
        let row = norm.joined(separator: " ")
        for spec in specs {
            guard let kwRange = keywordRange(spec.keywords, in: row) else { continue }
            let after = String(row[kwRange.upperBound...])
            if let v = firstNumber(in: after, range: spec.range) {
                return (spec.metric, v, spec.label)
            }
        }
        return nil
    }

    // MARK: - 汎用項目（全項目取り込み）

    private static func genericItem(tokens: [String], norm: [String]) -> HealthItem? {
        guard let vi = norm.firstIndex(where: { isValueToken($0) }), vi >= 1 else { return nil }
        guard let num = numberTokens(in: norm[vi]).first, num > 0, num < 100000 else { return nil }

        let label = cleanLabel(tokens[0..<vi].joined(separator: " "))
        guard isAcceptableLabel(label) else { return nil }

        var unit = ""
        if vi + 1 < tokens.count, isUnitLike(norm[vi + 1]) { unit = tokens[vi + 1] }

        return HealthItem(name: label, value: ScannedHealthData.format(num), unit: unit)
    }

    /// 数値だけで構成されたトークンか（"248" "6.8" "30-149" など。"HBA1C" や "(TG)" は除外）
    private static func isValueToken(_ norm: String) -> Bool {
        guard norm.contains(where: { $0.isNumber }) else { return false }
        let stripped = norm.filter { !("0123456789./-,".contains($0)) }
        return stripped.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private static func isUnitLike(_ norm: String) -> Bool {
        if norm == "%" { return true }
        let hasLetter = norm.contains { $0.isLetter }
        let hasDigit = norm.contains { $0.isNumber }
        return hasLetter && !hasDigit && norm.count <= 6
    }

    private static func isAcceptableLabel(_ label: String) -> Bool {
        let n = normalize(label)
        guard !n.isEmpty, n.count <= 24 else { return false }
        guard n.contains(where: { $0.isLetter }) else { return false }
        for kw in skipKeywords where n.contains(kw) { return false }
        return true
    }

    private static func cleanLabel(_ s: String) -> String {
        s.trimmingCharacters(in: CharacterSet(charactersIn: " 　:：・|"))
    }

    // MARK: - 血圧

    private static func bloodPressure(in norm: [String]) -> String? {
        for token in norm {
            // "132/86" のように、両側が純粋な数値のトークンだけを血圧として扱う（"MG/DL" は除外）
            let parts = token.split(separator: "/", maxSplits: 1).map(String.init)
            guard parts.count == 2, isPureNumber(parts[0]), isPureNumber(parts[1]),
                  let sys = Double(parts[0]), let dia = Double(parts[1]) else { continue }
            if (70...260).contains(sys) && (40...160).contains(dia) {
                return "\(Int(sys))/\(Int(dia))"
            }
        }
        return nil
    }

    private static func isPureNumber(_ s: String) -> Bool {
        !s.isEmpty && s.allSatisfy { $0.isNumber || $0 == "." }
    }

    // MARK: - 数値・キーワード

    private static func keywordRange(_ keywords: [String], in line: String) -> Range<String.Index>? {
        for kw in keywords {
            if let r = line.range(of: kw.uppercased()) { return r }
        }
        return nil
    }

    private static func firstNumber(in text: String, range: ClosedRange<Double>) -> Double? {
        for token in numberTokens(in: text) where range.contains(token) { return token }
        return nil
    }

    private static func numberTokens(in text: String) -> [Double] {
        var results: [Double] = []
        var current = ""
        func flush() {
            if !current.isEmpty, let d = Double(current) { results.append(d) }
            current = ""
        }
        for ch in text {
            if ch.isNumber {
                current.append(ch)
            } else if ch == "." && !current.isEmpty && !current.contains(".") {
                current.append(ch)
            } else {
                flush()
            }
        }
        flush()
        return results
    }

    // MARK: - 行のグルーピング・正規化

    private static func groupRows(_ blocks: [TextBlock]) -> [[TextBlock]] {
        let sorted = blocks.sorted { $0.midY < $1.midY }
        var rows: [[TextBlock]] = []
        for block in sorted {
            if var last = rows.last,
               let anchor = last.first,
               abs(block.midY - anchor.midY) <= max(0.012, anchor.height * 0.6) {
                last.append(block)
                rows[rows.count - 1] = last
            } else {
                rows.append([block])
            }
        }
        return rows
    }

    private static func splitTokens(_ s: String) -> [String] {
        s.split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "　" }).map(String.init)
    }

    /// 全角英数字・記号を半角化し、英字を大文字に統一する
    private static func normalize(_ s: String) -> String {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return half.uppercased()
    }
}
