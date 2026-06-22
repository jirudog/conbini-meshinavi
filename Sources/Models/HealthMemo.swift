import Foundation

/// 健診メモの「その他の検査項目」1件（マッピング対象外の項目も丸ごと記録するため）。
struct HealthItem: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String = ""   // 項目名（例: AST(GOT)）
    var value: String = ""  // 値（例: 26）
    var unit: String = ""   // 単位（例: U/L）
}

/// 健診メモ（端末内保存のみ。診断・治療判断は行わない）
struct HealthMemo: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    var triglyceride: String = ""   // 中性脂肪
    var hba1c: String = ""          // HbA1c
    var fastingGlucose: String = "" // 空腹時血糖
    var ldl: String = ""            // LDL
    var hdl: String = ""            // HDL
    var weight: String = ""         // 体重
    var waist: String = ""          // 腹囲
    var bloodPressure: String = ""  // 血圧
    var memo: String = ""           // メモ

    /// 上記以外に取り込んだ検査項目（AST/ALT/尿酸/γGTP/総コレステロールなど）
    var items: [HealthItem] = []
}
