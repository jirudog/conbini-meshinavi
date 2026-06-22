import Foundation

/// OCRブロックを表として扱うための共通ユーティリティ（行グルーピング・正規化・数値抽出）。
enum OCRUtil {
    /// 位置情報付きブロックを「行（X順トークン配列）」に整形する
    static func rows(from blocks: [TextBlock]) -> [[String]] {
        groupRows(blocks).map { row in
            row.sorted { $0.minX < $1.minX }.map { $0.text }
        }
    }

    static func groupRows(_ blocks: [TextBlock]) -> [[TextBlock]] {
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

    /// 全角→半角・大文字化
    static func normalize(_ s: String) -> String {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return half.uppercased()
    }

    /// 文字列中の数値（小数1つ許可）をすべて返す
    static func numbers(in text: String) -> [Double] {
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

    /// 範囲内に収まる最初の数値
    static func firstNumber(in text: String, range: ClosedRange<Double>) -> Double? {
        for n in numbers(in: text) where range.contains(n) { return n }
        return nil
    }

    /// いずれかのキーワード（正規化済みで比較）の出現範囲
    static func keywordRange(_ keywords: [String], in normalizedLine: String) -> Range<String.Index>? {
        for kw in keywords {
            if let r = normalizedLine.range(of: normalize(kw)) { return r }
        }
        return nil
    }
}
