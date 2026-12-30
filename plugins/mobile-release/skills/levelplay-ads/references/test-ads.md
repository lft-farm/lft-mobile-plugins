# テスト広告の確認

公開前の版（TestFlight、内部テスト、直接入れた版）を配る前と、広告を見る・見てもらう・自動操作で開く前に通す。1 台・1 アプリ・1 回ごとに照らし、前回の結果を使い回さない。管理画面の変更は依頼の範囲に従う。画面名は公式資料（英語版、2026-12-30 確認）の表記で、実際の管理画面とは違うことがある。

## 本物を見せない理由

- Unity は、公開前のアプリの確認に使う[端末の登録](https://docs.unity.com/en-us/grow/dashboard/test-devices)と[テストモード](https://docs.unity.com/en-us/grow/ads/optimization/test-ads-integration)を求めている。本物の広告をベータテスターへ配ることは規約に反し、公開前のタップは自動の不正検知にかかる（[FAQ](https://docs.unity.com/en-us/grow/ads/references/faq)）。
- 社員などの手動クリックは、限られた通常のテストを除き不正に当たる。自動化した要求も、うっかり起きた操作も含む。判断は Unity が行う（[方針](https://unity.com/legal/invalid-activity-policy)）。「通常のテストだから大丈夫」とこちらで決めない。

## 配る前

テスターは頼まなくてもアプリを開く。下の 3 つは登録した端末にしか効かないため、ほかのテスターは守れない。本物の広告を要求しない版だとコードか成果物で確かめてから配る（[アプリ側の守り](implementation.md#入り口と寿命)）。

## 照らすこと

3 つとも「はい」で、初めて広告を見てよい。「不明」は「いいえ」と同じに扱う。

### 1. 追跡の許可

番号が渡らない端末では、テスト端末の登録が効かない。Unity も、iOS で広告 ID を登録するには[追跡の許可が要る](https://docs.unity.com/en-us/ads-ios/4.22.0/sdk-integration/test-integration)としている。管理画面の「登録済み」からは、許可の有無が分からない。

- **iOS**　「設定 → プライバシーとセキュリティ → トラッキング」で対象アプリがオンか。アプリを開かずに確かめる。拒否、未選択、制限中は広告用の番号（IDFA）が[すべてゼロになる](https://developer.apple.com/documentation/adsupport/asidentifiermanager/advertisingidentifier)。一覧に無いアプリは未選択とみなす。許可を尋ねる画面は起動しないと出ないので、起動しても広告を要求しない版だと確かめられたときだけ、許可を選ぶための起動を頼んでよい。確かめられなければ、先にアプリを直す。
- **Android**　端末の設定で広告 ID が削除されていないか。削除後はゼロが返る。対象 SDK が Android 13 以上なら、結合後の Manifest に `AD_ID` 権限も要る（[Google](https://support.google.com/googleplay/android-developer/answer/6048248)）。

許可するかは本人が決める。子ども向けなどで番号を使わないアプリに、確認のためだけに権限を足さない。番号が使えないときは、模擬広告で画面と報酬の動きだけを確かめる。

### 2. 番号の一致

いま端末にある番号と、LevelPlay と配信元に登録した番号が同じか。

- 番号は端末に 1 つなので、対象アプリを開かずに読める。Android は端末の広告の設定画面に出る。iOS の設定画面には出ないため、番号を表示する別のアプリで読む（[端末の登録](https://docs.unity.com/en-us/grow/dashboard/test-devices)の資料に例がある）。条件になるのは、そのアプリの追跡の許可で、資料にある Personalized Ads の切り替えではない。読む手段が無ければ「不明」。
- 番号を会話、ログ、Issue に出さない。本人が手元で見比べ、「一致・不一致・不明」だけを受け取る。Integration Helper は番号をログの末尾に出す（[iOS](https://docs.unity.com/en-us/grow/levelplay/sdk/ios/integration-helper)、[Android](https://docs.unity.com/en-us/grow/levelplay/sdk/android/integration-helper)）ので、生ログは共有しない。
- **iOS**　Apple の公開資料には、番号が変わる条件の記載が見つからなかった。保存せず毎回読むことを勧めているため、「アプリからのトラッキング要求を許可」を切り替えた後や端末を初期化した後は、同じと決めつけず見比べ直す。
- **Android**　利用者がいつでもリセット・削除できる。

### 3. 配信元ごとのテスト設定

LevelPlay と配信元の設定は別々。両方を照らす。

- **LevelPlay**　Settings の Test devices で対象アプリを選び、端末の行で広告の出し手と広告枠を選んで「Test ads」にする。端末を足しただけで出し手が未選択なら「いいえ」。選んでいない広告枠には本物が出うるので、確認中に表示されうる枠はすべて選ぶ。[24 時間以内に戻る](https://docs.unity.com/en-us/grow/levelplay/platform/get-started/integration-testing)ので、見る直前に読み直す。資料にあるのは「選んだ出し手の広告だけが届く」ことまでで、中身がテスト広告になるとは書かれていない。
- **Unity Ads**　端末の登録は必須。LevelPlay への登録とは別で、Monetization の Testing または Settings の Test devices にある。登録した端末だけテストモードになるという説明は [Google の連携資料](https://developers.google.com/admob/ios/mediation/unity)にあり、Unity の資料は登録の必要までしか書いていない。登録済みで 1 と 2 も「はい」なら、見る前の確認ではここを「はい」とする。1 本目がテスト広告と見分けられなければ「いいえ」に戻し、原因が分かるまで次を見ない。
- **Unity Ads の全端末テストモード**　公開版がまだ無いアプリだけで使う。「Override client test mode」を有効にし、「Force test mode ON for all devices」を選ぶ。公開中の版があると、その利用者にもテスト広告が出る。置き場所は資料で分かれる（[プロジェクトの Settings](https://docs.unity.com/en-us/grow/ads/optimization/test-ads-integration)、[Settings の Test devices](https://docs.unity.com/en-us/ads-ios/4.22.0/sdk-integration/test-integration)、上の Google の資料では Monetization の Testing）。どこにも無ければ使わず、端末の登録と LevelPlay の「Test ads」をそろえる。
- **ほかの配信元**　その会社の公式資料にある方法で、端末をテスト用にする。方法が分からない配信元は「いいえ」。
- **配信元が複数**　1 つだけテストにしても、ほかから本物が届きうる。全部をテストにするか、テスト設定を確かめた 1 つに LevelPlay の「Test ads」で絞る。
- **ironSource Ads**　専用のテスト端末は、ほかの配信元には効かない。SDK の配信は 2026-12-31 で止まる（[配信元の寿命](delivery.md#配信元と成果物)）ため、以後の確認には使わない。
- **Integration test suite**　入札の配信元は Live / Test の Test を選ぶ。入札でない配信元は[本物でしか試せない](https://docs.unity.com/en-us/grow/levelplay/sdk/unity/integration-test-suite)ので読み込まない。

## 頼み方

1. そろうまでは、足りない設定の確認だけを頼む。視聴の手順は渡さない。バナーや起動時の広告があるアプリは開くだけで表示されるため、起動も頼まない（許可を選ぶための例外は 1 のとおり）。
2. そろったら、LevelPlay の設定を読み直してから 1 本だけ頼む。その配信元のテスト広告がどう見えるかを公式資料で調べ、先に伝える。広告の中身はタップしない。
3. テスト広告と見分けられない物が出たら、中身に触らず閉じる。閉じられなければアプリを終了する。やり直さず、3 つの確認に戻る。

記録は、許可の状態、番号の一致・不一致・不明、配信元ごとのテスト設定、照らした時刻だけにする。端末名や管理画面の値は書かない。

## 公開前の後片付け

- 全端末に強制したテストモードを外し、管理画面を読み直して確かめる。残すと公開版の利用者にもテスト広告が出る。外した後に公開前の版で広告を見るなら、3 つを照らし直す。
- Integration Helper と test suite の呼び出しを外し、公開版では模擬広告に切り替わらないことを確かめる。配布経路の判定は守りなので消さない。
