import Foundation

/// 栄養成分表示のOCR結果から各数値を抽出するパーサ。
enum NutritionScanParser {

    private struct Field {
        let keywords: [String]
        let range: ClosedRange<Double>
        let assign: (inout NutritionFacts, Double) -> Void
    }

    /// 限定的なキーワードを先に処理する順序（飽和脂肪酸→脂質、糖質→炭水化物 など）
    private static let fields: [Field] = [
        Field(keywords: ["飽和脂肪酸"], range: 0...100) { $0.saturatedFat = $1 },
        Field(keywords: ["脂質"], range: 0...300) { $0.fat = $1 },
        Field(keywords: ["エネルギー", "熱量"], range: 0...3000) { $0.energy = $1 },
        Field(keywords: ["たんぱく質", "蛋白質", "たん白質", "タンパク質"], range: 0...300) { $0.protein = $1 },
        Field(keywords: ["糖質"], range: 0...600) { $0.sugar = $1 },
        Field(keywords: ["食物繊維"], range: 0...200) { $0.fiber = $1 },
        Field(keywords: ["炭水化物"], range: 0...600) { $0.carbs = $1 },
        Field(keywords: ["食塩相当量", "食塩"], range: 0...60) { $0.salt = $1 },
        Field(keywords: ["ナトリウム"], range: 0...20000) { $0.sodiumMg = $1 }
    ]

    static func parse(blocks: [TextBlock]) -> NutritionFacts {
        let rows = OCRUtil.rows(from: blocks)
        let normRows = rows.map { OCRUtil.normalize($0.joined(separator: " ")) }
        return parse(normalizedRows: normRows)
    }

    /// テスト用：正規化前の行を受け取る
    static func parse(lines: [String]) -> NutritionFacts {
        parse(normalizedRows: lines.map { OCRUtil.normalize($0) })
    }

    private static func parse(normalizedRows rows: [String]) -> NutritionFacts {
        var facts = NutritionFacts()

        for field in fields {
            for row in rows {
                guard let kw = OCRUtil.keywordRange(field.keywords, in: row) else { continue }
                let after = String(row[kw.upperBound...])
                if let v = OCRUtil.firstNumber(in: after, range: field.range) {
                    field.assign(&facts, v)
                    break
                }
            }
        }

        // 単位の参考（"1食(78g)あたり" 等）
        for row in rows where row.contains("あたり") || row.contains("当たり") || row.contains("1食") || row.contains("100G") || row.contains("100ML") {
            facts.servingText = row
            break
        }

        return facts
    }
}
