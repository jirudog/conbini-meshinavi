import Foundation
import SwiftUI
import StoreKit

/// アプリの機能。無料/有料の区分をここで一元管理する。
/// 区分を変えたいときは `isPremium` を編集するだけでよい（UIや判定ロジックは変更不要）。
enum AppFeature: String, CaseIterable, Identifiable {
    case sceneSets      // シーン別おすすめ
    case foodJudge      // 食品判定
    case replacement    // 置き換え提案
    case favorites      // お気に入り
    case healthMemo     // 健診メモ
    case mealLog        // 食事記録（カレンダー）
    case goals          // 目的設定

    case symptom        // 症状から食材を探す
    case mealReview     // 食事のふりかえり
    case healthTrend    // 健診の推移

    var id: String { rawValue }

    /// 有料版でのみ利用できる機能か。
    var isPremium: Bool {
        switch self {
        case .symptom, .mealReview, .healthTrend: return true
        default: return false
        }
    }

    var title: String {
        switch self {
        case .sceneSets: return "シーン別おすすめ"
        case .foodJudge: return "食品判定"
        case .replacement: return "置き換え提案"
        case .favorites: return "お気に入り"
        case .healthMemo: return "健診メモ"
        case .mealLog: return "食事記録（カレンダー）"
        case .goals: return "目的設定"
        case .symptom: return "症状から食材を探す"
        case .mealReview: return "食事のふりかえり"
        case .healthTrend: return "健診の推移グラフ"
        }
    }

    var summary: String {
        switch self {
        case .symptom: return "症状に合わせて、食べていい食材・控えたい食材を提案します。"
        case .mealReview: return "週・月単位で判定の傾向や良い選択率を振り返れます。"
        case .healthTrend: return "健診の数値を項目別に折れ線グラフで確認できます。"
        default: return ""
        }
    }
}

/// 有料版の利用状態を StoreKit 2 で管理する。
/// 買い切り（非消費型）1本でプレミアム機能を解放する。
@MainActor
final class PremiumStore: ObservableObject {
    /// App Store Connect / StoreKit Configuration の商品ID
    static let premiumProductID = "com.frontier303.meshinavi.premium"

    private let defaults = UserDefaults.standard
    private let cacheKey = "isPremiumEntitled"   // 課金状態のキャッシュ（起動直後の表示用）
    private let devKey = "devPremiumUnlocked"     // 開発用の体験フラグ（DEBUGのみ操作可）

    @Published private(set) var isPremium: Bool
    @Published private(set) var product: Product?
    @Published private(set) var isWorking = false
    @Published var lastError: String?
    /// 開発用の体験フラグ（DEBUGビルドのUIからのみ操作）
    @Published private(set) var devUnlocked: Bool

    private var updatesTask: Task<Void, Never>?

    init() {
        self.isPremium = defaults.bool(forKey: cacheKey)
        self.devUnlocked = defaults.bool(forKey: devKey)
        updatesTask = listenForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit { updatesTask?.cancel() }

    func isUnlocked(_ feature: AppFeature) -> Bool {
        !feature.isPremium || isPremium
    }

    var premiumFeatures: [AppFeature] {
        AppFeature.allCases.filter { $0.isPremium }
    }

    /// 表示用の価格（取得できていなければ nil）
    var priceText: String? { product?.displayPrice }

    var canPurchase: Bool { product != nil }

    // MARK: - 商品取得

    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.premiumProductID])
            self.product = products.first
            if product == nil { lastError = "商品情報が見つかりませんでした" }
        } catch {
            lastError = "商品情報を取得できませんでした（通信状況をご確認ください）"
        }
    }

    // MARK: - 購入

    func purchase() async {
        guard let product else { lastError = "現在購入できません"; return }
        isWorking = true
        defer { isWorking = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                }
            case .userCancelled:
                break
            case .pending:
                lastError = "購入が保留中です。承認後に反映されます。"
            @unknown default:
                break
            }
        } catch {
            lastError = "購入に失敗しました。時間をおいて再度お試しください。"
        }
        await refreshEntitlements()
    }

    /// 購入の復元
    func restore() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await AppStore.sync()
        } catch {
            lastError = "購入情報の復元に失敗しました。"
        }
        await refreshEntitlements()
    }

    // MARK: - エンタイトルメント

    /// 現在の所有状況を確認して isPremium を更新する
    func refreshEntitlements() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.premiumProductID, transaction.revocationDate == nil {
                owned = true
            }
        }
        setPremium(owned)
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await transaction.finish()
                await self?.refreshEntitlements()
            }
        }
    }

    private func setPremium(_ entitled: Bool) {
        var value = entitled
        #if DEBUG
        value = entitled || devUnlocked
        #endif
        isPremium = value
        defaults.set(value, forKey: cacheKey)
    }

    // MARK: - 開発用（DEBUGビルドのみ）

    #if DEBUG
    func setDevUnlocked(_ on: Bool) {
        devUnlocked = on
        defaults.set(on, forKey: devKey)
        Task { await refreshEntitlements() }
    }
    #endif
}
