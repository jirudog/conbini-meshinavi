import SwiftUI
import PhotosUI
import UIKit

/// 栄養成分表示を撮って（スクショ/写真/カメラ）糖質・脂質・塩分などを読み取り、4段階判定する画面。
struct NutritionScanView: View {
    @State private var facts: NutritionFacts?
    @State private var photoItem: PhotosPickerItem?
    @State private var showPhotoPicker = false
    @State private var showCamera = false
    @State private var isScanning = false
    @State private var scanNotice: ScanNotice?

    private var cameraAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }
    private var verdict: NutritionVerdict? { facts.flatMap { NutritionJudge.judge($0) } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("商品パッケージの「栄養成分表示」を撮ると、糖質・脂質・塩分などを読み取って判定します。端末内で処理し、外部に送信しません。")
                    .font(.callout).foregroundStyle(Theme.textSecondary)

                captureButtons

                if let facts, let verdict {
                    verdictCard(verdict)
                    factsCard(facts)
                    Text("※ 表示単位（1食分／100gあたり等）を確認してください。栄養成分は商品により異なります。")
                        .font(.caption2).foregroundStyle(.tertiary)
                } else {
                    hintCard
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("栄養成分で判定")
        .navigationBarTitleDisplayMode(.inline)
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { await scan(item) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                showCamera = false
                if let image { Task { await scanImage(image) } }
            }
            .ignoresSafeArea()
        }
        .overlay { if isScanning { scanningOverlay } }
        .alert(item: $scanNotice) { n in
            Alert(title: Text(n.title), message: Text(n.message), dismissButton: .default(Text("OK")))
        }
    }

    private var captureButtons: some View {
        VStack(spacing: 10) {
            if cameraAvailable {
                Button { showCamera = true } label: {
                    Label("カメラで撮影して判定", systemImage: "camera")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }
            photoButton
        }
    }

    @ViewBuilder
    private var photoButton: some View {
        let label = Label("スクショ/写真から判定", systemImage: "doc.text.viewfinder")
            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
        if cameraAvailable {
            Button { showPhotoPicker = true } label: { label }.buttonStyle(.bordered)
        } else {
            Button { showPhotoPicker = true } label: { label }.buttonStyle(.borderedProminent)
        }
    }

    private func verdictCard(_ v: NutritionVerdict) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("判定").font(.title3.bold())
                Spacer()
                RatingBadge(rating: v.rating)
            }
            Text(v.reason).font(.callout).fixedSize(horizontal: false, vertical: true)

            if !v.highlights.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(v.highlights, id: \.self) { h in
                        Text(h)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Capsule().fill(Color(.tertiarySystemBackground)))
                            .overlay(Capsule().stroke(Color(.separator), lineWidth: 1))
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Label("アドバイス", systemImage: "lightbulb.fill").font(.caption.bold()).foregroundStyle(.orange)
                Text(v.advice).font(.callout).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .fill(Theme.card)
                .overlay(RoundedRectangle(cornerRadius: Theme.corner).stroke(v.rating.color.opacity(0.6), lineWidth: 2))
        )
    }

    private func factsCard(_ f: NutritionFacts) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("読み取った栄養成分").font(.headline)
                Spacer()
                if let s = f.servingText { Text(s).font(.caption2).foregroundStyle(.secondary).lineLimit(1) }
            }
            row("エネルギー", f.energy, "kcal")
            row("たんぱく質", f.protein, "g")
            row("脂質", f.fat, "g")
            row("　飽和脂肪酸", f.saturatedFat, "g")
            row("炭水化物", f.carbs, "g")
            row("　糖質", f.sugar, "g")
            row("　食物繊維", f.fiber, "g")
            row("食塩相当量", f.salt, "g")
            row("ナトリウム", f.sodiumMg, "mg")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    @ViewBuilder
    private func row(_ label: String, _ value: Double?, _ unit: String) -> some View {
        if let value {
            HStack {
                Text(label).font(.callout)
                Spacer()
                Text("\(format(value)) \(unit)").font(.callout.weight(.medium))
            }
            Divider()
        }
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("撮るときのコツ", systemImage: "viewfinder").font(.headline)
            Text("・「栄養成分表示」の表が画面いっぱいになるように\n・明るく、まっすぐ、ピントを合わせて\n・1食分あたり/100gあたりの表記も一緒に")
                .font(.callout).foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private var scanningOverlay: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                Text("栄養成分を読み取り中…").font(.callout)
            }
            .padding(24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private func format(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }

    // MARK: - スキャン

    @MainActor
    private func scan(_ item: PhotosPickerItem) async {
        defer { photoItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            scanNotice = ScanNotice(title: "読み取れませんでした", message: "画像を読み込めませんでした。別の画像をお試しください。")
            return
        }
        await scanImage(image)
    }

    @MainActor
    private func scanImage(_ image: UIImage) async {
        isScanning = true
        defer { isScanning = false }
        let blocks = await TextRecognizer.recognizeBlocks(image)
        let parsed = NutritionScanParser.parse(blocks: blocks)
        guard !parsed.isEmpty else {
            scanNotice = ScanNotice(title: "栄養成分が見つかりませんでした",
                                    message: "「栄養成分表示」の表が画面いっぱいになるよう、明るくはっきり撮ると読み取りやすくなります。")
            return
        }
        facts = parsed
    }
}
