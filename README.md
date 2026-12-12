# LFT Mobile Plugins

iOS・Androidアプリの画面遷移、タッチ操作、端末テスト、Google Playの署名に使う、CodexとClaude Code向けのプラグイン集です。

Agent skills for designing, reviewing, and testing touch UI on iOS and Android, and for verifying Google Play release signing.

## mobile-ui

| スキル | できること |
| --- | --- |
| [`mobile-motion`](plugins/mobile-ui/skills/mobile-motion/SKILL.md) | 動きの提案と実装。開始・終了・キャンセル・動きを減らす設定まで仕様に含める。 |
| [`mobile-ui-review`](plugins/mobile-ui/skills/mobile-ui-review/SKILL.md) | セーフエリア、文字拡大、タッチ領域、キーボード、OSの戻る操作を確認する。 |
| [`mobile-device-qa`](plugins/mobile-ui/skills/mobile-device-qa/SKILL.md) | 関連する変更で、指を重ねるE2EとAndroidのシステムBackを検証する。 |

Swift／SwiftUI、Kotlin／Jetpack Compose、Flutter、React Native、Unityの実装・確認ポイントを収録しています。v0.1の実行例はFlutter、SwiftUI、Composeです。

## mobile-release

[android-play-signing](plugins/mobile-release/skills/android-play-signing/SKILL.md) は、Google Play用の鍵の準備・照合・復旧を扱います。新規アプリではGoogleが管理するアプリ署名鍵とアプリごとに保管するアップロード鍵を使い分けます。既存アプリでは登録済みの証明書を先に確認します。

「このAABがPlay Consoleのアップロード証明書と一致するか確認して」と依頼できます。付属の検証ツールはJDK 17以上で動作します。必要な入力はAABと公開証明書のSHA-256だけです。秘密鍵やパスワードをチャットに貼る必要はありません。

[既存アプリの移行手順](plugins/mobile-release/skills/android-play-signing/references/existing-apps.md)では、署名元の調査、Macのキーチェーンへの移行、別媒体からの復元、切り戻しをアプリごとに確認します。`--compare` を使うと、移行前後のAABをPlay Consoleの同じアップロード証明書と照合できます。パッケージ名とバージョンコードは別途確認します。

## インストール

使うプラグインの追加コマンドを選んでください。

**Codex**

```sh
codex plugin marketplace add LFT-FARM/lft-mobile-plugins
codex plugin add mobile-ui@lft-mobile-plugins
codex plugin add mobile-release@lft-mobile-plugins
```

**Claude Code**

```sh
claude plugin marketplace add LFT-FARM/lft-mobile-plugins
claude plugin install mobile-ui@lft-mobile-plugins
claude plugin install mobile-release@lft-mobile-plugins
```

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
