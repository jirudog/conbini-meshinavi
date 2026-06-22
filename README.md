# コンビニ健康メシナビ（仮）

> コンビニ飯でも、選び方は変えられる。

健康診断で中性脂肪・血糖値・腹囲・脂質などが気になり始めた人が、コンビニ・スーパー・外食で
「何を選ぶか / 何を避けるか / どう置き換えるか」をその場で迷わず判断できるようにする、
**食事選択サポートアプリ**です。

医療診断・治療アプリではありません。生活改善・食事選択の参考情報を提供します。

---

## 技術スタック

| 項目 | 内容 |
|------|------|
| プラットフォーム | iOS（ネイティブ） |
| UI | SwiftUI |
| 最小OS | iOS 17.0 |
| 状態管理 | `ObservableObject`（`AppState`） |
| 永続化 | UserDefaults（端末内のみ・Codable JSON） |
| データ | バンドルされた JSON（`Resources/Data/`） |
| サーバー / ログイン / 外部API / 広告 / 課金 | **なし** |
| プロジェクト生成 | [XcodeGen](https://github.com/yonyz/XcodeGen)（`project.yml`） |

個人情報は収集・外部送信しません。すべて端末内で完結します。

---

## セットアップ・ビルド手順

```bash
# 1. XcodeGen でプロジェクトを生成（project.yml から .xcodeproj を作る）
brew install xcodegen          # 初回のみ
xcodegen generate

# 2. Xcode で開く
open MeshiNavi.xcodeproj

# 3. シミュレータを選んで Run（⌘R）
```

CLI からビルド・起動する場合：

```bash
xcodebuild -project MeshiNavi.xcodeproj -scheme MeshiNavi \
  -sdk iphonesimulator -destination 'name=iPhone 16' build
```

> `MeshiNavi.xcodeproj` は `project.yml` から生成される成果物です。
> ソースやデータを追加したら `xcodegen generate` を再実行してください。

---

## ディレクトリ構成

```
.
├── project.yml                 # XcodeGen 定義
├── Sources/
│   ├── App/                    # アプリ起動・ルーティング
│   ├── Models/                 # FoodItem / MealSet / Rating / UserGoal / HealthMemo ...
│   ├── Logic/                  # JudgmentEngine（判定ロジック）
│   ├── Data/                   # DataStore（JSON読み込み）
│   ├── State/                  # AppState（端末内保存）
│   ├── Theme/                  # 配色・共通UIパーツ
│   └── Views/                  # 各画面
└── Resources/
    ├── Data/                   # foods.json / mealsets.json / replacements.json
    └── Assets.xcassets         # アプリアイコン・アクセントカラー
```

**UIと判定ロジック・データは分離しています。** 判定ルールはハードコードしすぎず、
食品スコアと「強制ルール（idの集合）」で表現しているため、後から調整しやすい構造です。

---

## 主な画面

| 画面 | 内容 |
|------|------|
| 初回免責同意 | 初回起動時に必ず表示。同意状態は端末内に保存 |
| ホーム | シーン/ツール/記録への入口。**3タップ以内**でおすすめセットに到達 |
| シーン別おすすめセット | 朝 / 昼 / 間食 / 飲み物 / スーパー / 外食 をカードUIで表示 |
| **コンビニで選ぶ（カゴ判定）** | 店頭で商品名を入力して足していくと、その場で **4段階判定がライブ更新**。商品名はマスタにあいまいマッチ（例「コク旨味噌ラーメン」→ラーメンとして判定）。置き換え候補・食事記録への保存も |
| **栄養成分を撮って判定** | パッケージ裏の「栄養成分表示」をカメラ/写真でOCRし、糖質・脂質・塩分・カロリーから **4段階判定**＋アドバイス（端末内処理・外部送信なし） |
| **症状から食材を探す** | 中性脂肪・血糖値・腹囲・脂質・塩分などの症状を選ぶと、コンビニ食＋一般食材から「食べていい食材／控えたい食材」を提案 |
| 食品判定 | カテゴリから食品を選び、組み合わせを **4段階判定**（理由・注意点・置き換え案つき） |
| 置き換え提案 | 「菓子パンをやめたい」等の習慣を、現実的な代替に置き換え |
| **食事記録（カレンダー）** | 月カレンダーで日々の食事を記録。記録のある日は判定色で表示。マスタにない食品は自由入力でも追加可 |
| **食事のふりかえり** | 週/月単位で判定の内訳・良い選択率・日別傾向・よく記録した食品を集計し可視化。記録画面の📊から開く |
| お気に入り | よく使うセットを端末内に保存 |
| 健診メモ | 健診数値のメモ（診断・治療判断はしない）。**血液検査結果のスクショから全項目を自動取り込み**（端末内OCR） |
| **健診の推移** | 中性脂肪・HbA1c・体重・腹囲・血圧（上/下）などを項目別に折れ線グラフ表示。前回比・最小〜最大も。健診メモの📈から開く |
| 目的設定 / 設定 | 目的の複数選択、文字サイズ、免責の再表示 |

### 食品データ規模

食品マスタは **170件**（コンビニ食 100件＋一般食材・スーパー食材 70件）。
野菜・魚・肉・果物・大豆/豆類・乳製品・ナッツ・調味料など、自炊・外食でも使える一般食材を網羅。
各食材は `source`（コンビニ / スーパー / 一般食材）で区別している。

### 血液検査の取り込み（OCR・カメラ／スクショ）

健診メモの「＋」から、血液検査結果を **カメラ撮影** または **スクショ/写真** で取り込む。
OCRした数値を自動でフォームに反映し、内容を確認して保存する。

- **Vision フレームワークによる端末内OCR**。ネットワーク送信なし・外部APIなし（プライバシー方針を維持）。
- 取り込み元：
  - **カメラ撮影**（`CameraPicker` = `UIImagePickerController`。`NSCameraUsageDescription` 設定済み。実機のみ）
  - **スクショ/写真**（`PhotosPicker`。権限プロンプト不要）
- 表組みは bounding box で**行をグルーピングし、ラベル→結果列を対応づけ**て抽出（基準値列は誤検出しない）。
- **全項目を取り込む**：中性脂肪 / HbA1c / 空腹時血糖 / LDL / HDL / 体重 / 腹囲 / 血圧 は型付きフィールド（グラフ対応）へ。
  それ以外（AST・ALT・尿酸・γGTP・総コレステロール・身長など）も **「その他の検査項目」** として丸ごと記録（編集・追加可）。
- 実装：[TextRecognizer.swift](Sources/Logic/TextRecognizer.swift)（OCR・位置情報付き）/ [HealthScanParser.swift](Sources/Logic/HealthScanParser.swift)（既知項目＋汎用項目の抽出）/ [CameraPicker.swift](Sources/Views/CameraPicker.swift)。

### 無料版 / 有料版の分離

将来のApp内課金を見据え、機能を無料/有料に分離する仕組みを実装済み。

| 区分 | 機能 |
|------|------|
| 無料 | シーン別おすすめ・食品判定・置き換え提案・食事記録（カレンダー）・お気に入り・健診メモ・目的設定・設定 |
| 有料（PRO） | 症状から食材を探す・食事のふりかえり・健診の推移グラフ |

- 区分は `AppFeature.isPremium`（[PremiumStore.swift](Sources/State/PremiumStore.swift)）の1か所で定義。変更はここだけ。
- 有料機能は `PremiumGate` でラップし、未購入なら `PaywallView`（案内）を表示。
- **課金は StoreKit 2 で実装**（買い切り＝非消費型、商品ID `com.frontier303.meshinavi.premium`）。
  - `PremiumStore` が商品取得（`Product.products`）・購入（`product.purchase`）・復元（`AppStore.sync`）・
    エンタイトルメント監視（`Transaction.currentEntitlements` / `Transaction.updates`）を担当。
  - ローカル/シミュレータ検証用に [Products.storekit](Products.storekit)（StoreKit Configuration）を同梱し、スキームに設定済み。
  - 設定 →「プラン」で 現在のプラン / 有料版の機能を見る / 購入を復元。DEBUGビルドのみ「体験モード」トグルあり。

> **課金フローのテスト**：購入ダイアログは StoreKit Configuration が有効な状態で動く。
> Xcodeでスキーム `MeshiNavi` を選んで実行（Products.storekit が適用される）か、
> 実機の Sandbox / TestFlight で確認する。`simctl` 直接起動では Configuration が適用されないため、
> 購入ボタンは「商品情報を準備中…」のフォールバック表示になる（正常動作）。
> 本番公開時は App Store Connect に同一の商品IDで非消費型アイテムを登録する。

### 症状別おすすめのしくみ

`Sources/Logic/SymptomEngine.swift` が、各食材のスコア（糖質/脂質/塩分リスク・健康度など）から
症状ごとの適性を**自動計算**する。食材を追加すれば、症状別の提案にも自動で反映される。

---

## 判定ロジックの考え方

4段階判定：**おすすめ / まあOK / 量に注意 / 今日は避けたい**

1. **スコア方式** — 各食品の `healthScore` / `sugarRisk` / `fatRisk` / `saltRisk` /
   `snackRisk` などを合算し、しきい値で4段階に分類。
2. **強制ルール** — 点数に関係なく注意/避けたいにする組み合わせ
   （例：菓子パン＋加糖飲料、カップ麺＋おにぎり2個、ラーメン＋ごはん など）。
3. 上記の **悪い方を最終判定** として採用し、理由・注意点・置き換え案を提示。

> 判定ロジックは `Sources/Logic/JudgmentEngine.swift`、データは `Resources/Data/foods.json` に
> 集約されています。spec の判定例12件が期待どおりになることを確認済みです。

---

## 免責

本アプリは、コンビニ・スーパー・外食などでの食事選択をサポートするための一般的な情報提供アプリです。
病気の診断・治療・予防・医療判断を目的としたものではありません。
中性脂肪・血糖値・血圧・服薬・持病に関する判断は、医師・管理栄養士など専門家にご相談ください。
栄養成分は商品ごとに異なるため、実際の商品表示を確認してください。

---

## 今後の拡張方針

[FUTURE.md](FUTURE.md) を参照してください。
