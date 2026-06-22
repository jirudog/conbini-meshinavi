import Foundation

/// 健診メモのうち、推移グラフに使える数値項目。
enum HealthMetric: String, CaseIterable, Identifiable {
    case triglyceride
    case hba1c
    case fastingGlucose
    case ldl
    case hdl
    case weight
    case waist
    case systolicBP   // 血圧（上・収縮期）
    case diastolicBP  // 血圧（下・拡張期）

    var id: String { rawValue }

    var label: String {
        switch self {
        case .triglyceride: return "中性脂肪"
        case .hba1c: return "HbA1c"
        case .fastingGlucose: return "空腹時血糖"
        case .ldl: return "LDL"
        case .hdl: return "HDL"
        case .weight: return "体重"
        case .waist: return "腹囲"
        case .systolicBP: return "血圧(上)"
        case .diastolicBP: return "血圧(下)"
        }
    }

    var unit: String {
        switch self {
        case .triglyceride, .fastingGlucose, .ldl, .hdl: return "mg/dL"
        case .hba1c: return "%"
        case .weight: return "kg"
        case .waist: return "cm"
        case .systolicBP, .diastolicBP: return "mmHg"
        }
    }

    /// 数値が「下がるほど良い」傾向の指標か（矢印の色付けに使用。診断はしない）。
    /// HDLは高い方が良いとされるため例外。体重・腹囲・中性脂肪などは下向きを good 扱い。
    var lowerIsBetter: Bool {
        switch self {
        case .hdl: return false
        default: return true
        }
    }

    /// HealthMemo から対象項目の生文字列を取り出す
    func rawString(from memo: HealthMemo) -> String {
        switch self {
        case .triglyceride: return memo.triglyceride
        case .hba1c: return memo.hba1c
        case .fastingGlucose: return memo.fastingGlucose
        case .ldl: return memo.ldl
        case .hdl: return memo.hdl
        case .weight: return memo.weight
        case .waist: return memo.waist
        case .systolicBP, .diastolicBP: return memo.bloodPressure
        }
    }

    /// 文字列から数値を抽出。血圧は "120/80" を上下に分解する。
    func value(from memo: HealthMemo) -> Double? {
        switch self {
        case .systolicBP: return HealthMetric.bloodPressureParts(memo.bloodPressure).systolic
        case .diastolicBP: return HealthMetric.bloodPressureParts(memo.bloodPressure).diastolic
        default: return HealthMetric.parseNumber(rawString(from: memo))
        }
    }

    /// "120/80"（全角スラッシュも可）を 収縮期・拡張期 に分解
    static func bloodPressureParts(_ s: String) -> (systolic: Double?, diastolic: Double?) {
        let normalized = s.replacingOccurrences(of: "／", with: "/")
        let parts = normalized.split(separator: "/", maxSplits: 1).map(String.init)
        let systolic = parts.indices.contains(0) ? parseNumber(parts[0]) : nil
        let diastolic = parts.indices.contains(1) ? parseNumber(parts[1]) : nil
        return (systolic, diastolic)
    }

    static func parseNumber(_ s: String) -> Double? {
        var digits = ""
        var seenDot = false
        var started = false
        for ch in s {
            if ch.isNumber {
                digits.append(ch); started = true
            } else if ch == "." && started && !seenDot {
                digits.append(ch); seenDot = true
            } else if started {
                break
            }
        }
        return Double(digits)
    }
}
