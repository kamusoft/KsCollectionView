# Exploration: android-sample-status-bar-contrast

## 課題 / 動機

Android の Sample で、ライトの表示のときに、画面の上端の時刻と電波・電池のアイコンが白で描かれ、明るい背景の上でほとんど見えない。iOS の Sample は黒で描かれ、はっきり見える。

変更 `user-docs` のタスク 4.3 (README のスクリーンショットの撮影) で見つけた (2026-10-10)。撮るときに時刻を固定する設定を外しても、同じ表示だった。ルートの README に載せた Android の 3 枚 (`assets/android-list.png`・`android-grid.png`・`android-grouping.png`) に、この表示のまま写っている。

`user-docs` は Sample を変えないと決めていた (proposal の Non-Goals) ので、オーナーの判断で、画像はそのまま載せ、Sample の表示は本 change で扱うことにした (2026-10-10)。

調査 (ksn-autopilot 2026-12-26、起点 51ed427):

- 原因は Sample の側にある。Sample は `targetSdk` 36 (`samples/android/app/build.gradle.kts:25`、値は `android/gradle/libs.versions.toml`) なので、Android 15 以降では、アプリが何も指定しなくても画面が端まで広がり、上端の背後に Sample の下地が透ける。一方、アイコンの明暗は Activity の指定かテーマの属性で決まる。`samples/android/app/src/main/kotlin/jp/kamusoft/kscollectionview/samples/android/MainActivity.kt` は明暗を指定しておらず、テーマの親 `android:Theme.Material.Light.NoActionBar` (`samples/android/app/src/main/res/values/themes.xml:5`) もアイコンを暗くしないので、ライトでも白のままになる
- 修正前の再現 (Pixel 8 の定義・Android 16 のエミュレータ): ライトの下地 #F2F2F7 に白のアイコンで、コントラストは 1.12。「端末がダーク・Sample がライト」でも同じ。ダークの下地 #0D1321 では白で読める (18.55)
- Android 10 では、上端に OS のテーマの色 (ライトは灰 #757575、ダークは黒) の帯があり、アイコンは読めていた。画面が端まで広がらないため、起きない
- ライブラリの本体は、ウインドウの端の扱いとアイコンの明暗に触れていない (`android/kscollectionview/src/` に該当する呼び出しが無い)。利用者のアプリの上端の見え方は、アプリ自身の指定で決まる
- 実機では確かめていない (委任状により実機は使わない)

## 検討した選択肢 (却下案と理由を含む)

- 採用: `enableEdgeToEdge()` を引数なしで呼ぶ。Activity の表示モード (Sample の外観を上書き済み) からアイコンの明暗が決まり、Android 10〜14 でも画面が端まで広がって、見え方が 15 以降と揃う
- 却下: テーマの属性 `android:windowLightStatusBar` をライトのテーマにだけ書く。アイコンの明暗だけは直るが、Android 14 以前と 15 以降で上端の見え方が分かれたまま残る。画面を端まで広げる指定を明示するという、オーナーの決定にも合わない
- 却下: `enableEdgeToEdge` に `SystemBarStyle` で色を渡す。OS の部品を塗り替えない方針に反する

## 決定事項

起票消化 backlog-20261226 の委任の準備でオーナーが決めた (2026-12-26)。

- Sample の起動時に画面を端まで広げる指定 (`enableEdgeToEdge`) を明示し、上端のアイコンの明暗を Sample の外観 (ライト / ダーク / システム) に合わせる。上端の色は指定しない (`2026-09-26-sample-dark-mode-toggle` の「OS の部品を塗り替えない」方針に沿う)
- 直した後に README の 6 枚 (Android 3 枚・iOS 3 枚) を撮り直す。端末は前回と同じ組 (iPhone 17・iOS 27.0 と、Pixel 8 定義・Android 16)。iOS はメニューからたどって開く
- 見た目の正は、承認済みのモック `kasane/backlog-runs/backlog-20261226/artifacts/android-sample-status-bar-contrast/`
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): `MainActivity.onCreate` で `enableEdgeToEdge()` を引数なしで呼ぶ。Android 10〜14 では、下端のナビゲーションバーも黒の帯から、OS が外観に合わせた幕を敷く形に変わる (画面を端まで広げる指定に含まれる変化として受け入れる)
- 自律決定 (ksn-autopilot、根拠: 優先順の 2・`kasane/handbook/cross/test-execution.md`): アイコンの明暗は、既存の `SampleAppearanceReflectionTest` の起動のテストに足して確かめる。上端の見え方はエミュレータの画像で確かめる
- 蒸留時に反映: handbook・`kasane/handbook/cross/user-docs-writing.md` — 節「今の 6 枚の、揃っていない点」を消す (2 点とも解消した)。「撮り方」に、撮り直し (2026-12-26) も iPhone 17 (iOS 27.0) と Pixel 8 の定義 (Android 16) で撮ったことと、iOS はメニューからたどる操作をコミットしない一時的な UI テストで行い、その画面を `simctl io` で撮ったことを足す。記録の指し先に、この change の `evidence/verification-and-screenshots.md` を足す

## ADR 候補

なし (Sample だけの、元に戻しやすい修正)

## 未決の論点

なし (下は起票のときの論点と、その答え)

- 原因はどこか → 「課題 / 動機」の調査のとおり
- ダークの表示と、実機での見え方 → ダークはエミュレータで確かめた。実機は確かめていない
- README の 6 枚の撮り直し (iOS はメニューからたどって開く) → この change で行った
- ライブラリの本体の問題ではないことの確認 → 本体は上端の表示に触れていない

## UI 素材

見た目の正は、委任状の「承認済みモック」(`kasane/backlog-runs/backlog-20261226/artifacts/android-sample-status-bar-contrast/`、2026-12-26 オーナー承認)。

## 変更級の推奨

S (Sample の起動の 1 か所とそのテスト、画像の差し替えだけで済む。ライブラリの本体・公開 API・仕様に触れない)
