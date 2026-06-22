import Foundation
import Vision
import UIKit
import CoreGraphics

/// 認識した1ブロック。rect は正規化座標（左上原点・y下向き）。
struct TextBlock {
    let text: String
    let rect: CGRect

    var midY: CGFloat { rect.midY }
    var minX: CGFloat { rect.minX }
    var height: CGFloat { rect.height }
}

/// 画像から文字を認識する（Vision・端末内処理。ネットワーク送信なし）。
enum TextRecognizer {
    /// 位置情報付きのブロック配列を返す。表組みの行・列を扱うため bounding box を保持する。
    static func recognizeBlocks(_ image: UIImage) async -> [TextBlock] {
        guard let cg = image.cgImage else { return [] }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { req, _ in
                let observations = (req.results as? [VNRecognizedTextObservation]) ?? []
                let blocks: [TextBlock] = observations.compactMap { obs in
                    guard let text = obs.topCandidates(1).first?.string else { return nil }
                    let bb = obs.boundingBox // 左下原点・正規化
                    let rect = CGRect(x: bb.minX, y: 1 - bb.maxY, width: bb.width, height: bb.height)
                    return TextBlock(text: text, rect: rect)
                }
                continuation.resume(returning: blocks)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.usesLanguageCorrection = false

            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do { try handler.perform([request]) }
                catch { continuation.resume(returning: []) }
            }
        }
    }

    /// 互換用：上→下の行配列
    static func recognize(_ image: UIImage) async -> [String] {
        await recognizeBlocks(image).sorted { $0.midY < $1.midY }.map { $0.text }
    }
}
