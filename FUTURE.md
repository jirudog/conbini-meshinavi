# 今後の拡張方針メモ

MVP（初期版）では機能を増やしすぎず、**朝コンビニ・昼コンビニ・間食・飲み物・置き換え提案**に集中している。
以下は将来追加しやすいように設計上の余地を残してある項目。

## 設計上、拡張を見据えている点

- **データはJSON管理**（`Resources/Data/`）。食品・セット・置き換えルールはコード変更なしで追加・編集できる。
- **UIと判定ロジックを分離**。`JudgmentEngine` はスコア＋強制ルール（idの集合）で表現しており、
  ルールの追加・調整がしやすい。
- **永続化は `AppState` に集約**。保存先を UserDefaults → SQLite/SwiftData 等へ差し替えやすい。
- **有料版を見据えた機能分離**。画面はRouteベースでHomeから独立しているため、
  一部機能の有料化（フラグ分岐）が容易。

## 追加候補（優先度順の目安）

### 実装済み（v1.1〜v1.2）
- ✅ 食事記録（カレンダー連動・`MealLog` / `MealLogView`）
- ✅ 一般食材の大幅拡充（食品マスタ 100→170件・`source` 区分）
- ✅ 症状別おすすめ食材提案（`SymptomEngine` / `SymptomGuideView`）
- ✅ 食事記録のふりかえり（週/月の判定傾向・良い選択率・よく食べた食品／`MealReviewView`）
- ✅ 健診数値の推移グラフ（項目別の折れ線・前回比／`HealthMetric` / `HealthTrendView` / `LineChartView`）
- ✅ 血圧（上/下）の記録と推移グラフ対応（`HealthMetric.systolicBP` / `.diastolicBP`）
- ✅ 無料/有料の機能分離レイヤー（`AppFeature` / `PremiumStore` / `PremiumGate` / `PaywallView`）
- ✅ 血液検査スクショの自動取り込み（端末内OCR・Vision／`TextRecognizer` / `HealthScanParser`。表組みの行グルーピング対応）
- ✅ カメラ撮影での取り込み（`CameraPicker` / `NSCameraUsageDescription`）
- ✅ 全項目取り込み（既知8項目以外も「その他の検査項目」として丸ごと記録・編集可／`HealthItem`）
- ✅ コンビニで選ぶ（カゴ判定）＝店頭ライブ判定。商品名のあいまいマッチ／置き換え提案／記録保存（`LiveJudgeView` / `DataStore.resolveFood`）
- ✅ 栄養成分OCR判定。栄養成分表示を撮って糖質・脂質・塩分・カロリーから判定（`NutritionFacts` / `NutritionScanParser` / `NutritionJudge` / `NutritionScanView` / 共通 `OCRUtil`）

- ✅ App内課金の実装（StoreKit 2・買い切り＝非消費型／`PremiumStore` + `Products.storekit` + スキーム設定）

### 次に検討
- App Store Connect での商品登録・Sandbox/TestFlight での購入テスト（コードは実装済み）
- バーコード読み取り（方式A：自分専用辞書・端末内）
- 食事記録と健診メモの相関ヒント表示
- 健診推移の改善幅サマリ（期間比較・連続改善の可視化）
- スクショ取り込みの強化（検査日の自動読み取り、OCR誤読しやすい単位の補正、取り込み結果のハイライト表示、複数ページ／複数枚の連続取り込み）
- 「その他の検査項目」もグラフ化（任意項目を推移表示）

### StoreKit 移行メモ
- 課金導線はすべて `PremiumStore` に集約済み。差し替え箇所は `unlockTrial()`（→ purchase）/ `restore()`（→ AppStore.sync）/ `isPremium`（→ Transaction.currentEntitlements 監視）。
- UI（`PaywallView` / `PremiumGate` / 設定のプラン欄）はそのまま流用可能。
- 有料/無料の区分変更は `AppFeature.isPremium` の1か所のみ。
- ふりかえりの期間拡張（任意期間・前週/前月比較・連続記録日数）
- 1週間メニュー提案
- 甘いもの削減チャレンジ（記録＋達成）
- 通知機能（朝/昼の選択・記録リマインド）
- ホーム画面ウィジェット（今日の記録・おすすめ）

### 中期
- コンビニ別おすすめ商品（セブン/ローソン/ファミマ等のデータ層を追加）
- バーコード読み取りで商品判定
- 目的（`UserGoal`）に応じた判定の重み付け
  - 現状は目的を保存・表示のみ。判定エンジンに目的別の係数を渡せる余地あり。

### 後回し（MVPでは対象外）
- AI相談機能
- クラウド同期 / 家族共有
- 管理画面からの食品データ更新
- Web版との連携・LP集客
- App Store用スクリーンショット自動生成

## App Store 審査・表現の注意（継続遵守）

- 「中性脂肪を下げます」「糖尿病を改善します」等の **断定・医療効果表現は使わない**。
- 「食事選択をサポートします」「健康管理の参考情報です」「医師・管理栄養士に相談してください」を基本トーンに。
- 初回免責同意・免責文言（設定から再表示可）を維持する。
- 栄養成分は商品表示を確認する旨を明記し続ける。

## アプリアイコンについて

`Resources/Assets.xcassets/AppIcon.appiconset/icon_1024.png` は
Pillow で生成した仮アイコン（おにぎり＋チェックマーク）。
本番公開前にデザインを差し替えることを推奨。

## アプリ名

仮名「コンビニ健康メシナビ」で開発中。公開前に最終名称・バンドル表示名（`project.yml` の
`INFOPLIST_KEY_CFBundleDisplayName`）を確定する。
