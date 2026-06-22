import SwiftUI

/// 有料機能をラップし、未購入なら案内（ペイウォール）を表示する。
struct PremiumGate<Content: View>: View {
    let feature: AppFeature
    @ViewBuilder let content: () -> Content
    @EnvironmentObject var premium: PremiumStore

    var body: some View {
        if premium.isUnlocked(feature) {
            content()
        } else {
            PaywallView(highlight: feature)
        }
    }
}

/// 有料版の案内画面。現状は体験アンロック。将来はApp内課金の購入導線に置き換える。
struct PaywallView: View {
    var highlight: AppFeature?
    @EnvironmentObject var premium: PremiumStore

    private var purchaseButtonTitle: String {
        if let price = premium.priceText { return "購入して全機能を解放（\(price)）" }
        return premium.canPurchase ? "購入して全機能を解放" : "商品情報を準備中…"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "crown.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.yellow)
                    Text("有料版で使える機能です")
                        .font(.title2.bold())
                    if let highlight {
                        Text(highlight.summary.isEmpty ? highlight.title : highlight.summary)
                            .font(.callout)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 12)

                VStack(alignment: .leading, spacing: 12) {
                    Text("有料版でできること").font(.headline)
                    ForEach(premium.premiumFeatures) { f in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.title).font(.callout.weight(.semibold))
                                if !f.summary.isEmpty {
                                    Text(f.summary).font(.caption).foregroundStyle(Theme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            if f == highlight {
                                Spacer()
                                Text("この機能").font(.caption2).foregroundStyle(Theme.accent)
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))

                VStack(spacing: 10) {
                    Button {
                        Task { await premium.purchase() }
                    } label: {
                        HStack {
                            if premium.isWorking { ProgressView().tint(.white) }
                            Text(purchaseButtonTitle)
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!premium.canPurchase || premium.isWorking)

                    Button("購入を復元") { Task { await premium.restore() } }
                        .font(.callout)
                        .disabled(premium.isWorking)
                }

                if let err = premium.lastError {
                    Text(err).font(.caption).foregroundStyle(.red)
                }

                Text("買い切り（非消費型）です。一度購入すれば同じApple IDで継続してご利用いただけます。無料版でも、シーン別おすすめ・食品判定・置き換え提案・食事記録・健診メモはそのままご利用いただけます。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("有料版のご案内")
        .navigationBarTitleDisplayMode(.inline)
    }
}
