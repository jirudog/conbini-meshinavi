import SwiftUI
import PhotosUI
import UIKit

/// 健診メモ画面（端末内保存のみ。診断・治療判断は行わない）
struct HealthMemoView: View {
    @EnvironmentObject var appState: AppState
    @State private var editing: HealthMemo?
    @State private var photoItem: PhotosPickerItem?
    @State private var showPhotoPicker = false
    @State private var showCamera = false
    @State private var isScanning = false
    @State private var scanNotice: ScanNotice?

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    var body: some View {
        content
            .navigationTitle("健診メモ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(item: $editing) { memo in
                HealthMemoEditView(memo: memo) { updated in
                    appState.upsertMemo(updated)
                }
            }
            .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
            .onChange(of: photoItem) { _, newItem in
                guard let newItem else { return }
                Task { await scan(newItem) }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { image in
                    showCamera = false
                    if let image { Task { await scanImage(image) } }
                }
                .ignoresSafeArea()
            }
            .overlay { if isScanning { scanningOverlay } }
            .alert(item: $scanNotice) { notice in
                Alert(title: Text(notice.title), message: Text(notice.message), dismissButton: .default(Text("OK")))
            }
    }

    @ViewBuilder
    private var content: some View {
        Group {
            if appState.healthMemos.isEmpty {
                ContentUnavailableView {
                    Label("健診メモはまだありません", systemImage: "doc.text")
                } description: {
                    Text("健診結果をメモできます。スクショから取り込むこともできます。診断や治療判断は医師にご相談ください。")
                } actions: {
                    if cameraAvailable {
                        Button {
                            showCamera = true
                        } label: {
                            Label("カメラで撮影して取り込む", systemImage: "camera")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    Button {
                        showPhotoPicker = true
                    } label: {
                        Label("スクショ/写真から取り込む", systemImage: "doc.text.viewfinder")
                    }
                    .buttonStyle(.bordered)
                    Button("手入力で追加") { editing = HealthMemo() }
                }
            } else {
                List {
                    Section {
                        ForEach(appState.healthMemos) { memo in
                            Button { editing = memo } label: { memoRow(memo) }
                                .buttonStyle(.plain)
                        }
                        .onDelete { idx in
                            for i in idx { appState.removeMemo(appState.healthMemos[i]) }
                        }
                    } footer: {
                        Text("この画面は健診結果のメモ用です。診断や治療判断は医師にご相談ください。")
                    }
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if !appState.healthMemos.isEmpty {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.healthTrend) {
                    Image(systemName: "chart.xyaxis.line")
                }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                if cameraAvailable {
                    Button { showCamera = true } label: {
                        Label("カメラで撮影して取り込む", systemImage: "camera")
                    }
                }
                Button { showPhotoPicker = true } label: {
                    Label("スクショ/写真から取り込む", systemImage: "doc.text.viewfinder")
                }
                Button { editing = HealthMemo() } label: {
                    Label("手入力で追加", systemImage: "square.and.pencil")
                }
            } label: {
                Image(systemName: "plus")
            }
        }
    }

    private var scanningOverlay: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                Text("スクショを読み取り中…").font(.callout)
            }
            .padding(24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    @MainActor
    private func scan(_ item: PhotosPickerItem) async {
        defer { photoItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            scanNotice = ScanNotice(title: "読み取れませんでした",
                                    message: "画像を読み込めませんでした。別の画像をお試しください。")
            return
        }
        await scanImage(image)
    }

    /// 画像（スクショ／カメラ）からOCRし、取り込み結果を確認フォームに渡す
    @MainActor
    private func scanImage(_ image: UIImage) async {
        isScanning = true
        defer { isScanning = false }
        let blocks = await TextRecognizer.recognizeBlocks(image)
        let scanned = HealthScanParser.parse(blocks: blocks)
        guard !scanned.isEmpty else {
            scanNotice = ScanNotice(title: "数値が見つかりませんでした",
                                    message: "健診の数値を読み取れませんでした。明るくはっきり写った画像だと精度が上がります。手入力でも追加できます。")
            return
        }
        editing = scanned.toMemo()
    }

    private func memoRow(_ memo: HealthMemo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(memo.date.formatted(date: .long, time: .omitted))
                .font(.headline)
            let parts = summaryParts(memo)
            if parts.isEmpty {
                Text(memo.memo.isEmpty ? "（記入なし）" : memo.memo)
                    .font(.callout).foregroundStyle(.secondary)
            } else {
                Text(parts.joined(separator: " / "))
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
    }

    private func summaryParts(_ m: HealthMemo) -> [String] {
        var parts: [String] = []
        if !m.triglyceride.isEmpty { parts.append("中性脂肪 \(m.triglyceride)") }
        if !m.hba1c.isEmpty { parts.append("HbA1c \(m.hba1c)") }
        if !m.fastingGlucose.isEmpty { parts.append("空腹時血糖 \(m.fastingGlucose)") }
        if !m.weight.isEmpty { parts.append("体重 \(m.weight)") }
        if !m.waist.isEmpty { parts.append("腹囲 \(m.waist)") }
        if !m.bloodPressure.isEmpty { parts.append("血圧 \(m.bloodPressure)") }
        if !m.items.isEmpty { parts.append("ほか\(m.items.count)項目") }
        return parts
    }
}

/// 取り込み結果などの通知
struct ScanNotice: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

/// 健診メモの入力フォーム
struct HealthMemoEditView: View {
    @State var memo: HealthMemo
    let onSave: (HealthMemo) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("日付", selection: $memo.date, displayedComponents: .date)
                }
                Section("血液検査") {
                    field("中性脂肪", "mg/dL", $memo.triglyceride)
                    field("HbA1c", "%", $memo.hba1c)
                    field("空腹時血糖", "mg/dL", $memo.fastingGlucose)
                    field("LDL", "mg/dL", $memo.ldl)
                    field("HDL", "mg/dL", $memo.hdl)
                }
                Section("身体") {
                    field("体重", "kg", $memo.weight)
                    field("腹囲", "cm", $memo.waist)
                    field("血圧", "例: 120/80", $memo.bloodPressure)
                }
                Section {
                    ForEach($memo.items) { $item in
                        itemRow($item)
                    }
                    .onDelete { memo.items.remove(atOffsets: $0) }
                    Button {
                        memo.items.append(HealthItem())
                    } label: {
                        Label("項目を追加", systemImage: "plus.circle")
                    }
                } header: {
                    Text("その他の検査項目")
                } footer: {
                    Text("AST・ALT・尿酸・γGTP・総コレステロールなど、上記以外の項目もここに記録できます。")
                }
                Section("メモ") {
                    TextField("自由記入", text: $memo.memo, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section {
                    Text("この画面は健診結果のメモ用です。診断や治療判断は医師にご相談ください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("健診メモ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { onSave(memo); dismiss() }
                }
            }
        }
    }

    private func field(_ title: String, _ placeholder: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(placeholder, text: text)
                .multilineTextAlignment(.trailing)
                .keyboardType(.numbersAndPunctuation)
                .frame(maxWidth: 160)
        }
    }

    private func itemRow(_ item: Binding<HealthItem>) -> some View {
        HStack(spacing: 8) {
            TextField("項目名", text: item.name)
                .frame(maxWidth: .infinity, alignment: .leading)
            TextField("値", text: item.value)
                .multilineTextAlignment(.trailing)
                .keyboardType(.numbersAndPunctuation)
                .frame(width: 70)
            TextField("単位", text: item.unit)
                .multilineTextAlignment(.leading)
                .frame(width: 56)
                .foregroundStyle(.secondary)
        }
    }
}
