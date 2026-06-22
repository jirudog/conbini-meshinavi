import SwiftUI

/// 初回免責同意画面（初回起動時に必ず表示）
struct ConsentView: View {
    @EnvironmentObject var appState: AppState

    private let body1 = """
本アプリは、コンビニ・スーパー・外食などでの食事選択をサポートするための一般的な情報提供アプリです。病気の診断、治療、予防、医療判断を目的としたものではありません。

中性脂肪、血糖値、血圧、服薬、持病に関する判断は、医師・管理栄養士など専門家にご相談ください。体調不良や強い症状がある場合は、医療機関に相談してください。

栄養成分は商品ごとに異なるため、実際の商品表示を確認してください。
"""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("コンビニ健康メシナビ")
                            .font(.largeTitle.bold())
                        Text("コンビニ飯でも、選び方は変えられる。")
                            .font(.title3)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.top, 24)

                    Label("はじめにお読みください", systemImage: "info.circle.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.accent)

                    Text(body1)
                        .font(.body)
                        .lineSpacing(4)

                    Text("このアプリは食事選択の参考情報を提供するもので、医療アプリではありません。")
                        .font(.callout)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
            }

            VStack(spacing: 8) {
                Button {
                    appState.hasAgreedConsent = true
                } label: {
                    Text("同意して始める")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 16)
            .background(.bar)
        }
        .background(Theme.background.ignoresSafeArea())
    }
}
