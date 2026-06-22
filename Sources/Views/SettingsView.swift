import SwiftUI

/// 設定画面
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var premium: PremiumStore
    @State private var showConsent = false

    var body: some View {
        Form {
            premiumSection

            Section("目的") {
                NavigationLink {
                    GoalSettingView()
                } label: {
                    HStack {
                        Label("目的を設定", systemImage: "target")
                        Spacer()
                        Text(goalSummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("表示") {
                Toggle(isOn: $appState.useLargeText) {
                    Label("文字を大きくする", systemImage: "textformat.size")
                }
            }

            Section("このアプリについて") {
                Button {
                    showConsent = true
                } label: {
                    Label("免責事項を読む", systemImage: "info.circle")
                }
                HStack {
                    Label("バージョン", systemImage: "number")
                    Spacer()
                    Text(appVersion).foregroundStyle(.secondary)
                }
            }

            Section {
                Text("本アプリは食事選択をサポートする情報提供アプリです。診断・治療を目的としたものではありません。気になる数値や症状は、医師・管理栄養士など専門家にご相談ください。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("設定")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showConsent) {
            NavigationStack {
                DisclaimerReadView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("閉じる") { showConsent = false }
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private var premiumSection: some View {
        Section {
            HStack {
                Label("現在のプラン", systemImage: "crown.fill")
                    .foregroundStyle(premium.isPremium ? Color(red: 0.85, green: 0.6, blue: 0.1) : Theme.textPrimary)
                Spacer()
                Text(premium.isPremium ? "有料版" : "無料版")
                    .foregroundStyle(.secondary)
            }
            if !premium.isPremium {
                NavigationLink {
                    PaywallView()
                } label: {
                    Label("有料版の機能を見る", systemImage: "sparkles")
                }
                Button {
                    Task { await premium.restore() }
                } label: {
                    Label("購入を復元", systemImage: "arrow.clockwise")
                }
                .disabled(premium.isWorking)
            }
            #if DEBUG
            Toggle(isOn: Binding(
                get: { premium.devUnlocked },
                set: { premium.setDevUnlocked($0) }
            )) {
                Label("体験モード（開発用）", systemImage: "hammer")
            }
            #endif
        } header: {
            Text("プラン")
        } footer: {
            Text(premium.isPremium
                 ? "有料機能（症状から食材を探す・食事のふりかえり・健診の推移）が使えます。"
                 : "症状から食材を探す・食事のふりかえり・健診の推移は有料版（買い切り）の機能です。")
        }
    }

    private var goalSummary: String {
        appState.goals.isEmpty ? "未設定" : "\(appState.goals.count)件選択中"
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        return v
    }
}

/// 免責事項の読み取り専用表示
struct DisclaimerReadView: View {
    private let text = """
本アプリは、コンビニ・スーパー・外食などでの食事選択をサポートするための一般的な情報提供アプリです。病気の診断、治療、予防、医療判断を目的としたものではありません。

中性脂肪、血糖値、血圧、服薬、持病に関する判断は、医師・管理栄養士など専門家にご相談ください。体調不良や強い症状がある場合は、医療機関に相談してください。

栄養成分は商品ごとに異なるため、実際の商品表示を確認してください。
"""
    var body: some View {
        ScrollView {
            Text(text)
                .font(.body)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
        }
        .navigationTitle("免責事項")
        .navigationBarTitleDisplayMode(.inline)
    }
}
