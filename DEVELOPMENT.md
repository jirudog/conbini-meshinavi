# 開発メモ — コンビニ健康メシナビ（MeshiNavi）

最終更新: 2026-12-14（Claude）

## どんなアプリか

健康診断の数値が気になり始めた人が、コンビニ・スーパー・外食で「何を選ぶか／避けるか／どう置き換えるか」をその場で判断できる食事選択サポートアプリ。医療・診断アプリではない。

- 表示名（仮）: コンビニ健康メシナビ / Bundle ID: `com.frontier303.meshinavi`
- IAP: 買い切り ¥480 `com.frontier303.meshinavi.premium`
- iOS 17+、SwiftUI、UserDefaults（端末内）、同梱 JSON データ、Vision OCR、XcodeGen
- 機能の一覧と構成は `README.md`、拡張方針は `FUTURE.md`
- **このリポジトリは公開（public）**。秘密情報やユーザーの個人情報を書かないこと

## 現状（2026-12-14）

機能はそろっているが、App Store 提出の準備はまだ始めていない。公開の優先順位は、いろ日記 → 保証ノート → 推しパレ → 医療費ノートの後。2026-12-01 の評価では提出まで 2〜4 日の作業量。

## 公開までの残タスク

- [ ] 名前の「（仮）」を外して正式名を決める（ユーザーが決める）
- [ ] 「症状から食材を探す」系の表現を見直す（ガイドライン 1.4.1・薬機法。治療・効果をうたわない）
- [ ] プライバシーポリシー・サポートページを作る（他アプリは `jirudog.github.io/app-support/<app>/` 形式）
- [ ] `PrivacyInfo.xcprivacy` を追加、アプリ内に規約・プライバシーへのリンク
- [ ] `project.yml` の `DEVELOPMENT_TEAM` を `RFASBFSARK` に
- [ ] 単体テストを追加（判定ロジック・OCR 解析）
- [ ] App Store Connect 登録・IAP・スクリーンショット・TestFlight → 審査提出（Xcode 27.2 でビルド）

---

## エージェント間の引き継ぎルール（Claude ⇄ Codex 共通）

Claude の使用上限に達したときなどに、Codex など別のエージェントがこのメモだけを見て開発を続けられるようにしています。

1. **始める前に** `git fetch` して最新の `main`（またはこのメモに書かれた作業ブランチ）から始める。開いている PR があれば先に中身を確認する。
2. **作業はブランチで行い、PR で `main` にマージする。** ユーザーは「PR のマージはエージェントが自分でしてよい」としている（2026-11-29）。
3. **手を止める・別のエージェントに替わる前に、必ずコミットして GitHub に push する。** Mac に残っただけの変更は、次のエージェントからは見えない。途中の作業でも WIP コミットでよいので push する。
4. **区切りごとにこのファイルの「現状」と「残タスク」を更新する**（日付つきで）。
5. App Store Connect への提出・本番サーバーの変更・課金設定の変更など**取り消せない操作は、ユーザー本人の了承を得てから**行う。
6. ユーザーへの説明・質問は**日本語**で、短く。専門用語はかみくだく。

## 共通の開発環境（2026-12-14 時点）

| 項目 | 内容 |
|---|---|
| 開発機 | ユーザーの MacBook Air（M5）。macOS 26.7.3 ＋ **Xcode 27.2**（iOS 27.2 SDK） |
| クローン場所 | `~/Developer/<リポジトリ名>`（いろ日記だけ古いクローンが `~/Desktop/iOS/MoodPalette` と `~/Documents/GitHub/MoodPalette` にもある） |
| Apple Developer | 個人登録・**Team ID `RFASBFSARK`**（2027-12-02 更新）。将来は法人へ移行予定 |
| プロジェクト生成 | 多くのアプリは XcodeGen（`brew install xcodegen` → `xcodegen generate`）。`.xcodeproj` は生成物なのでコミットしない |
| SDK の期限 | 2027年4月以降のアップロードは iOS 27 SDK 必須（ITMS-90725）。各アプリは Xcode 27.2 でビルドし直してからアップロードする |
| App Store Connect | ユーザーが Mac の Chrome でサインインして操作する。Apple からのメールはユーザーの iCloud に届き、Gmail に転送されている |
| 問い合わせ先 | `support@frontier303.com` |

### よく使うコマンド（XcodeGen のアプリ）

```sh
xcodegen generate
# シミュレータでビルド・テスト
xcodebuild -scheme <Scheme> -destination 'platform=iOS Simulator,name=iPhone 16' test
# iCloud(CloudKit) の entitlements があるアプリを署名なしでシミュレータビルドするとき
xcodebuild -scheme <Scheme> -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- build
```

### TestFlight へのアップロード手順

1. `project.yml`（または Xcode）の `CURRENT_PROJECT_VERSION`（ビルド番号）を上げてコミット。
2. Release でアーカイブして App Store Connect へ送る（Xcode の Organizer でも可）：
   ```sh
   xcodebuild -scheme <Scheme> -configuration Release -destination 'generic/platform=iOS' \
     -archivePath build/<Scheme>.xcarchive -allowProvisioningUpdates archive
   # ExportOptions.plist: method=app-store-connect, destination=upload, teamID=RFASBFSARK
   xcodebuild -exportArchive -archivePath build/<Scheme>.xcarchive \
     -exportOptionsPlist ExportOptions.plist -exportPath build/export -allowProvisioningUpdates
   ```
3. App Store Connect で処理完了（10〜30分）を待ち、TestFlight のグループに配布する。
4. 実機への直接インストールは、Mac にケーブルでつないで `xcodebuild` / Xcode の Run でも可。

## 全アプリ共通の方針

- 広告なし・有料広告（Apple Search Ads 含む）も当面なし。集客は ASO（ストア検索）・事前注文・ユーザーが共有したくなる画像・知人テスターで行う。X のフォロワーは少ないので X 頼みにしない。
- ログイン・自前サーバーなし（KEI録を除く）。データは端末内とユーザー自身の iCloud だけ。
- EU では当面配信しない（中国も除外）。Small Business Program 適用。
- テスターは知人 10 人まで（TestFlight 公開リンクの上限で調整）。
- 医療・健康に触れるアプリは「診断・治療・効果」をうたわない（審査ガイドライン 1.4.1・薬機法）。
- 似たアプリの量産と見なされないよう（ガイドライン 4.3）、アプリごとに目的と見た目をはっきり分ける。
