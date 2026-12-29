# AGENTS.md

LFT Mobile Plugins を扱う AI エージェント共通の開発ガイド。

## 最初に読む文書（Read MASTER.md First）

作業やコード生成の前に、`docs/MASTER.md` があれば必ず最初に読み、索引から対象の仕様へ進む。
未整備の間は [README.md](README.md) を最初に読み、該当するスキルの `SKILL.md` と、そこから参照する手順を確認する。
文書一式を整備するときは `/init-docs` または `/asdd-init` を使う。

## 対象と変更範囲

Codex と Claude Code 向けに、iOS・Android アプリの開発と検証に使うスキルを配布する。

- [mobile-ui](plugins/mobile-ui/skills/) は画面遷移、タッチ操作、端末テストを扱う。入力のキャンセル、戻る操作、動きを減らす設定も確認する。
- [mobile-release](plugins/mobile-release/skills/) は提出物のアイコンと Google Play 署名を扱う。アプリ署名鍵とアップロード鍵を区別し、移行時は復元と署名を確認するまで旧方式を維持する。
- [mobile-feedback](plugins/mobile-feedback/skills/mobile-retrospective/SKILL.md) はモバイル固有の改善候補を扱う。汎用の振り返りは `ff-dev-toolkit` に任せ、同じ候補を二重に報告しない。マージ後にスキルの手順で効果が大きいと判断し、公開可能で重複のない改善だけを `lft-farm/lft-mobile-plugins` に自動起票する。その他は集計・提案までとし、振り返りから自動で実装・配布しない。

## 実装と検証

- スキルは `plugins/<plugin>/skills/<skill>/SKILL.md` に置く。追加・改名時は README、各プラグインの定義、両ホストの登録情報（`.agents/plugins/marketplace.json` と `.claude-plugin/marketplace.json`）の整合を確認する。
- 既存の書式に合わせ、判定のしきい値には意味が分かる名前を付ける。Python の回帰テストは `tests/` に置き、署名鍵や候補の保存先にはテスト専用の一時環境を使う。
- リポジトリのルートで `python3 -B -m unittest discover -s tests` を実行する。AAB の検証には JDK 17 以上の `java`、`javac`、`keytool`、`jarsigner` が必要。
- デモを変更したら [Field Notes デモ](README.md#field-notes-デモ) の手順に従う。Flutter は統合テスト、SwiftUI は Xcode の FieldNotes スキーム、Compose は Gradle と adb で確認する。実機、シミュレータ、エミュレータの結果を区別し、未検証の操作を明記する。
- フックの変更時は実際の発火、重複の有無、最終表示を確認する。自動実行の停止設定と、候補がないときの表示も検証する。

## コミットと PR

- Issue → 作業ブランチ → 実装 → テスト → push → PR → PR の最新 head SHA に対するセルフレビュー → 必要な修正と再検証 → マージの順で進める。
- コミットは `<type>: #<issue> <subject>` を基本とする。マージ後も確認が残る場合は `<type>(#<issue>): <subject>` と `Refs #<issue>` を使い、未完了の項目を残す。

## 実測の記録先

版の一覧や端末ごとの実測値など時間とともに変わる記録は、文書整備後は `docs/08-knowledge/YYYY-MM-DD-<slug>-evidence.md` に置く。
`docs/MASTER.md` の「実測の記録先」が整備されたら、その規定に従う。それまでは対象の作業報告に検証環境と結果を残す。

## スコープ外の発見（Out-of-Scope Finding Routing）

現 diff の回帰、現 Issue の受け入れ条件、既存契約、必須品質ゲート、Critical / Warning は現 PR で解消する。
それ以外の判定順は **YAGNI → インライン修正 → Issue 化** とする。

1. 現在の根拠・利用者影響・受け入れ条件が揃わなければ YAGNI とし、修正も起票もしない。
2. 必要かつ軽微な修正は近傍の設定変更も含め現 PR で行う。仕様判断、別モジュールへの波及、独立した検証、実装 10 行超（テスト・fixture を除く）のいずれかに該当する場合、または仕様判断・波及が不確かな場合は次へ進む。
3. 類似 Issue と既存の open `bundle` を検索する。同じ完了条件なら既存 Issue へのコメントにまとめる。本文の受け入れ条件は明示許可と競合確認がある場合だけ最小限追記する。
4. 完了条件が独立し、まとめられる既存の受け皿がない場合に限り、関連 Issue を示して `bundle` 単位で新規起票する。同じ PR からの複数の発見は原則 1 件にまとめる。

## 秘密情報の保護（Secrets Exposure Prevention）

- 秘密値を stdout / stderr に出すコマンドは実行しない。会話、ログ、PR コメントに一度でも値が残れば露出として扱う。
- 環境や設定の全出力、個別の秘密値の表示も禁止する。特に `printenv`、`cat .env*`、`cat key.properties`、`security find-generic-password -w`、`gh auth token` は実行しない。認証情報を扱う CLI のデバッグ出力は内容が不明なら有効にしない。
- 署名パスワードをコマンド引数に直接書かず、秘密鍵やキーストアを Git に含めない。照合には公開証明書の SHA-256 を使う。秘密値の診断は原則として有無だけ、必要でも先頭 5 文字と長さまでに留める。
- 露出時は値を再掲せず、キー名と影響範囲を直ちに報告し、ローテーションの要否を確認する。

## 不足情報の確認（Information Verification Protocol）

仕様、対象アプリ、アカウント、操作の許可範囲が不明なときは、資料と現状を照合する。
それでも情報が不足する場合は推測で補わず、該当する操作の前に必ずユーザーに確認する。秘密値の提示は求めない。
