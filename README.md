# LFT Mobile Plugins

iOS・Androidアプリの画面遷移、タッチ操作、端末テスト、Google Playの署名、LevelPlay広告の実装と診断、古い版への更新の案内と停止、開発後のスキル改善に使う、CodexとClaude Code向けのプラグイン集です。

Agent skills for mobile UI, device testing, Google Play signing, LevelPlay ads, update prompts for old versions and post-merge improvements to mobile skills.

## mobile-ui

| スキル | できること |
| --- | --- |
| [`mobile-motion`](plugins/mobile-ui/skills/mobile-motion/SKILL.md) | 動きの提案と実装。開始・終了・キャンセル・動きを減らす設定まで仕様に含める。 |
| [`mobile-ui-review`](plugins/mobile-ui/skills/mobile-ui-review/SKILL.md) | セーフエリア、文字拡大、キーボード、OSの戻る操作を確認する。小さなボタンはタップ領域の端も押し、隣の操作と押し分けられるか確かめる。 |
| [`mobile-device-qa`](plugins/mobile-ui/skills/mobile-device-qa/SKILL.md) | 複数の指を使う操作やAndroidのシステムBackを検証する。iPadで自動タップがずれる場合は、黒帯を含む画面と入力の座標系を照合する。画面の操作が要る確認は、シミュレーター、実機の自動操作、Computer Use の順で[エージェントが進める](plugins/mobile-ui/skills/mobile-device-qa/references/screen-operation.md)。残った操作だけを、正しい結果を添えて1つずつ利用者に頼む。 |

Swift／SwiftUI、Kotlin／Jetpack Compose、Flutter、React Native、Unityの実装・確認ポイントを収録しています。v0.1の実行例はFlutter、SwiftUI、Composeです。

## mobile-release

[levelplay-ads](plugins/mobile-release/skills/levelplay-ads/SKILL.md) は iOS・Android の広告配信を扱います。「公開版でバナーが出ない原因を調べて」「Unity Ads を同じ広告枠に追加して」といった依頼で、配布条件、SDK と配信設定、実機での取得と表示を順に確認します。アプリごとの広告形式や子ども向け設定を維持します。TestFlight などの公開前の版では、テスト広告が出ると[確かめられるまで](plugins/mobile-release/skills/levelplay-ads/references/test-ads.md)、開発者やテスターに広告の視聴を頼みません。

[app-icon-check](plugins/mobile-release/skills/app-icon-check/SKILL.md) は、初回申請・更新・再申請の前に、ストア掲載画像、提出物内のアイコン、端末のホーム画面とアプリ一覧を照合します。Android では AAB から作った APK の参照先をたどり、予備の画像に残った Unity ロゴも検出できます。iOS・iPadOS では対象の AppIcon、アーカイブ、処理済みビルドと端末の表示を確認します。

[android-play-signing](plugins/mobile-release/skills/android-play-signing/SKILL.md) は、Google Play用の鍵の準備・照合・復旧を扱います。新規アプリではGoogleが管理するアプリ署名鍵とアプリごとに保管するアップロード鍵を使い分けます。既存アプリでは登録済みの証明書を先に確認します。

「このAABがPlay Consoleのアップロード証明書と一致するか確認して」と依頼できます。付属の検証ツールはJDK 17以上で動作します。必要な入力はAABと公開証明書のSHA-256だけです。秘密鍵やパスワードをチャットに貼る必要はありません。

[既存アプリの移行手順](plugins/mobile-release/skills/android-play-signing/references/existing-apps.md)では、署名元の調査、Macのキーチェーンへの移行、別媒体からの復元、切り戻しをアプリごとに確認します。`--compare` を使うと、移行前後のAABをPlay Consoleの同じアップロード証明書と照合できます。パッケージ名とバージョンコードは別途確認します。

[app-update-gate](plugins/mobile-release/skills/app-update-gate/SKILL.md) は、古い版を使う人に更新を案内し、安全上の問題があれば一部の機能かアプリ全体を止める仕組みを扱います。「このアプリに強制アップデートを入れて」という依頼では、止める機能を確認してから組み込み、端末と提出物まで確かめます。「2.3.0 をリリースする」という依頼では、[案内、機能停止、全面停止のどれにするか](plugins/mobile-release/skills/app-update-gate/references/choose-strength.md)を根拠つきで1つ提案します。了承なしに停止を設定しません。

どの技術で作ったアプリも同じ判定になるよう、[動きの決まり](plugins/mobile-release/skills/app-update-gate/references/rules.md)と[共通のテストデータ](plugins/mobile-release/skills/app-update-gate/assets/cases.json)を置いています。見本のコードは、実際のアプリで動かした Swift と Flutter のものです。版の設定を配信するサーバーは含みません。

## mobile-feedback

[`mobile-retrospective`](plugins/mobile-feedback/skills/mobile-retrospective/SKILL.md) は、マージしたアプリの変更から、モバイルスキルに足りなかった手順や、別のアプリでも使える検証方法を拾います。既存スキルの改善を優先します。

**Git ワークフローの最後**で、マージ確認 → 後片付け → 導入先で必要な ACE・汎用振り返り → モバイルスキルの振り返り → 最終報告の順に進みます。ff-dev-toolkit は任意です。併用時は汎用の振り返り結果を再利用し、Git 操作やプロジェクトの知見記録を繰り返しません。

| 観測したこと | 扱い |
| --- | --- |
| 予測型 Back のキャンセル時だけフォーカスの復元を確認し損ねた | `mobile-device-qa` の現行手順を照合し、不足なら検証例を追加する候補にする |
| 複数のアプリでディープリンクのコールドスタート検証が必要になり、担当スキルがない | 発動条件と検証方法を独立させられる場合に新設を提案する |
| PR レビューの重複、ビルド待ち、特定アプリの実装事情 | 汎用振り返りや各プロジェクトの知見整理に任せる |

### 自動実行と手動実行

Python 3 を使います。両ホストの `UserPromptSubmit` フックが、モバイル構成のある Git リポジトリで、作業完了時にだけ振り返るようエージェントに案内します。マージの確認と対象判定はエージェントが行います。フックは会話履歴を読まず、記録・通信・マージ操作もしません。ホストでフックの信頼確認が必要な場合は [実行内容](plugins/mobile-feedback/hooks/context.py) を確認してください。

フックを使わない環境では、次の一文を導入先の Git ワークフローの末尾に置けます。

> モバイルアプリの PR のマージを確認し、後片付けと所定の知見整理・汎用振り返りを終えたら、最終報告前に有効な `mobile-feedback:mobile-retrospective` を PR ごとに一度だけ実行する。自動実行の無効設定を尊重する。

手動では「`mobile-retrospective` で、今回使ったモバイルスキルの改善点を振り返って」と依頼できます。マージ前は分析だけを行います。提案がなければ自動実行時の報告は増えません。

- `LFT_MOBILE_RETROSPECTIVE=off` でモバイル分だけを停止できます。特殊なディレクトリ構成では `on` でリポジトリの構成判定を省略できます。
- `RETROSPECTIVE_MODE=off` と `.asdd/config.json` の `features.retrospective=false` は `on` より優先します。`ask` では同じ作業で既に振り返りを承認した場合だけ自動実行します。

### 最終報告の読み方

自動実行では、新しい提案があるときだけ「モバイルスキルの振り返り」に「既存スキルの強化」または「新規スキルの追加」と対象名を表示します。両方の結果を報告する場合はモバイルの提案を先に表示します。続く「汎用ワークフローの振り返り」の「改善候補なし」は、開発手順についての判定です。実行順や候補の集計方法は変わりません。

### 提案から改善まで

同じ論点はリポジトリと PR 番号で重複を除きます。既存スキルでは異なる PR が2件、新設では異なるリポジトリが2件になったら、既存のスキルや Issue・PR と照合します。提案には変更内容と検証例を添えます。通常は提案までです。

**重大な見落としや繰り返す大きな手戻りを防げる改善**は、マージ後の振り返りで、この[公開リポジトリの Issues](https://github.com/lft-farm/lft-mobile-plugins/issues) に自動起票し、リンクを報告します。別のアプリにも使え、再現手順・期待結果・対象外の例が揃い、公開できるものに限ります。元のアプリ名、PR、ログなどは投稿しません。過去の提案の一括起票、実装、配布は行いません。

**現行スキルの指示そのものが誤っている場合は、1件目から訂正を自動起票します。** 指示に従った実測結果が元の目的や仕様に反すると確認できたときに、誤った指示と正しい判断の根拠も記載します。公開可否と重複は通常どおり確認します。好みの違い、適用漏れ、旧版だけの問題は対象外です。

起票には GitHub.com で認証済みの GitHub CLI（`gh api --paginate --slurp` 対応）が必要です。**提案だけにするには `LFT_MOBILE_ISSUES=off`** を設定します。既存の Issue・PR と重複する場合や確認できない場合は新規投稿しません。送信結果が不明な場合は `filing` として再投稿を止め、[振り返りの手順](plugins/mobile-feedback/skills/mobile-retrospective/SKILL.md)で照合します。

集計先はローカルの `~/.local/state/lft-mobile-plugins/candidates.sqlite3` です。論点とスキルの短い名前、改善・新設の区分、リポジトリ名のハッシュ、PR 番号、状態だけを保存します。アプリのコードやログは保存しません。両ホストで同じホームディレクトリを使うと集計を共有できます。

```sh
# このリポジトリから候補と状態を確認する
python3 -I plugins/mobile-feedback/skills/mobile-retrospective/scripts/candidates.py list
```

## インストール

使うプラグインの追加コマンドを選んでください。

**Codex**

```sh
codex plugin marketplace add LFT-FARM/lft-mobile-plugins
codex plugin add mobile-ui@lft-mobile-plugins
codex plugin add mobile-release@lft-mobile-plugins
codex plugin add mobile-feedback@lft-mobile-plugins
```

**Claude Code**

```sh
claude plugin marketplace add LFT-FARM/lft-mobile-plugins
claude plugin install mobile-ui@lft-mobile-plugins
claude plugin install mobile-release@lft-mobile-plugins
claude plugin install mobile-feedback@lft-mobile-plugins
```

**Google Antigravity**

[公式の手順](https://antigravity.google/docs/plugins/)のとおり、プラグインのフォルダーを `~/.gemini/config/plugins/` に置きます。更新するときは、クローンしたフォルダーで `git pull` をしてから、最後の `cp` をもう一度実行します。

```sh
git clone https://github.com/LFT-FARM/lft-mobile-plugins.git
mkdir -p ~/.gemini/config/plugins
cp -R lft-mobile-plugins/plugins/mobile-ui ~/.gemini/config/plugins/
```

Antigravity でスキルが呼ばれるところまでは確かめていません。`mobile-release` と `mobile-feedback` は、Antigravity では試していません。

たとえば「写真一覧から詳細に開くときに写真を拡大して。AndroidではシステムBackで同じ位置に戻り、別の写真を同時押ししても詳細は一つだけ開くことを確認して」と依頼できます。

## Field Notes デモ

写真をタップして詳細を開き、一度の戻る操作で一覧へ戻れる、小さな日記アプリです。写真は同じ5枚を各デモで共有します。

### Flutter（iOS・Android）

Flutter 3.44.6 で確認できる構成です。`flutter devices` で対象のIDを確認してください。

```sh
cd examples/flutter_demo
flutter pub get
flutter run -d <device-id>
flutter test integration_test/mobile_ui_test.dart -d <device-id>
```

テストでは2本の指を同時に接触させ、両方のリリース順で詳細が一つだけ開くことを確認します。キャンセル、戻ったときのスクロール位置、動きを減らす設定も対象です。Flutterのシステム戻るコールバックとAndroidのOS操作はそれぞれ別の経路です。

### SwiftUI（iOS 18以降）

`examples/swiftui_demo/FieldNotes.xcodeproj` をXcodeで開き、iPhoneシミュレータを選んで実行します。`FieldNotes` スキームのTestで、ナビゲーションバーの戻るボタンと画面端からのスワイプを確認できます。`project.yml` を変更したときは、デモのディレクトリで `xcodegen generate` を実行してください。

### Kotlin／Jetpack Compose（Android API 26以降）

`examples/compose_demo` をAndroid Studioで開き、JDK 17以上とAndroid SDK 36でビルドします。端末を一つ指定して計測テストを実行するには、以下のコマンドを使います。

```sh
cd examples/compose_demo
./gradlew :app:assembleDebug :app:assembleDebugAndroidTest
adb -s <device-id> install -r app/build/outputs/apk/debug/app-debug.apk
adb -s <device-id> install -r -t app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb -s <device-id> shell am instrument -w \
  com.lftfarm.fieldnotes.compose.test/androidx.test.runner.AndroidJUnitRunner
```

Androidの入力経路に2つのポインターとBackキーを送り、詳細が一つだけ積まれることを検証します。対応するジェスチャーナビゲーション端末では、端から戻る操作のキャンセルと確定も検証します。

### Androidの戻る操作を手で確認する

1. 一覧をスクロールして写真を開きます。システムBackを一度押し、一覧の位置が復元されることを確認します。
2. ジェスチャーナビゲーションで写真を開き直します。端から少しドラッグして、指を戻してから離します。詳細に留まることを確認します。
3. 同じ端から今度は戻る操作を確定します。一度で一覧に戻ることを確認します。端末・OS・ナビゲーション方式と結果を記録します。

操作方法別のテスト手順は [テスト入力のリファレンス](plugins/mobile-ui/skills/mobile-device-qa/references/input-recipes.md) にあります。

## ライセンス

コードとスキルは [MIT](LICENSE) です。デモ写真は [Unsplash License](https://unsplash.com/license) で、各写真へのリンクを [写真クレジット](examples/flutter_demo/PHOTO_CREDITS.md) に記載しています。
