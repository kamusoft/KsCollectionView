# Exploration: no-item-placeholder-overlaps-tall-header

## 課題 / 動機

起票元: ../KsAppKMP/kasane/changes/archive/2026-11-08-api-client-file-storage/deviation.md

KsAppKMP のリファレンスアプリの「API (ファイル)」のデモ (両 OS) は、説明・容量・アップロードの操作・並べ替えなど、画面の大半を占める背の高い中身を一覧のヘッダーに置き、画面全体を 1 つの一覧としてスクロールさせている (KsCollectionView 0.1.0-beta.3)。項目が無いときの 3 つの表示 (最初の読み込み中・失敗・空) は、表示範囲の真ん中に重なって手前に出るため、ヘッダーの中の操作や知らせを隠した。最初の読み込み中の表示を渡さない (Android は `KsPaging` の `loadingPlaceholder` が null、iOS は `pagingLoadingPlaceholder` を付けない) と、既定の待ちの印が同じ場所に重なる。KsAppKMP の ksn-autopilot の起票消化 (backlog-20261108、2026-11-08) の提案のレビューと実装中に見つかった。

ふるまいは利用者向けの手引きのとおりで、不具合ではない。kscollectionview-android と kscollectionview-ios の `references/paging.md` の「出る場所」の表に、「項目の代わりに、表示範囲の真ん中に重ねます。ヘッダーとフッターは、項目が無くても表示されます。重なったときは、この表示が手前になります」とある。

KsAppKMP 側の扱い: 項目が無いときの 3 つの表示を使わず、行が無いときの状態の表示をアプリが作ってヘッダーの末尾に置いた。既定の待ちの印が出ないよう、最初の読み込み中の表示には空の中身を渡した (`../KsAppKMP/apps/reference/androidApp/src/main/kotlin/jp/kamusoft/app/reference/ui/api/ApiFileDemoScreen.kt` は空の Composable、`../KsAppKMP/apps/reference/iosApp/iosApp/Views/Api/ApiFileDemoContent.swift` は `EmptyView`)。

提案する対応 (判断は KsCollectionView に委ねる): 背の高いヘッダーと組む一覧のために、項目が無いときの表示をヘッダーの下 (コンテンツの流れの中) に置く選択肢を持つか、今の重ねる形のまま、手引きに「背の高いヘッダーと組むときの作り方」と「既定の待ちの印を出さない書き方」を足す。

調査 (ksn-autopilot 2026-12-26、起点 805ee2f):

- 重なる原因: 0 件の表示は、両プラットフォームとも一覧の表示範囲に固定した入れ物で、ヘッダー / フッターを見ずに真ん中へ置いている。iOS は `ios/Sources/KsCollectionView/KsCollectionViewController.swift:2196` (`makePagingPlaceholderView`。`frameLayoutGuide` に固定) と `ios/Sources/KsCollectionView/KsPagingPlaceholderView.swift:25`、Android は `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsCollectionView.kt:869` (`matchParentSize` の箱をグリッドの前面に重ねる)
- 重なることは既存のテストが前提にしている (iOS `test0件の表示はヘッダーと重なっても手前に出て再試行を押せる`、Android `emptyDisplayOverHeaderIsFrontmostAndRetryIsTappable`)
- 退けた理由 (`kasane/changes/archive/2026-09-29-paging-state-machine/design.md` Decision 3) のうち「残りの高さを求める仕組みが要る」は、次の試作で小さく作れると分かった
  - iOS: 項目の無いセクションの余白は場所を取らない (iOS 27.0・17.5 で確認)。`KsCompositionalLayout` でフッターの属性と内容の長さをずらせば場所を空けられ、フッターは独立した枠のまま標準の差分のアニメーションで動く。ずらす量だけを変えるときに全体を無効化すると、ヘッダーの枠が推定の高さに戻り、スクロールした位置が先頭へ飛ぶ。表示範囲の変化用の無効化を使うと、枠の高さと位置が保たれる (同じ 2 つの OS で確認)
  - Android: `LazyVerticalGrid` は中身が表示範囲より短いとき、`verticalArrangement` に行の高さと全体の高さを渡して行の位置を決めさせる。残りの高さを自分で求めずに、フッターを下端に・表示を残りの真ん中に置ける。中身が収まらないときは上から順に並ぶ

## 検討した選択肢 (却下案と理由を含む)

- **iOS / Android とも、フッターの枠の中に、残りの高さの分の空白と 0 件の表示を入れる**: 却下。項目の数え方を変えずに済むが、項目が届いたときに枠が縮み、下端にあった利用者のフッターがいったんヘッダーのすぐ下へ飛んでから下へ流れる
- **iOS で、項目の無いセクションの余白で場所を空ける**: 却下。場所を取らない (上の試作)
- **Android で、残りの高さをヘッダーとフッターの高さから求めて 0 件の表示の項目の高さにする**: 却下。フッターは 0 件の表示より後に測られるため、高さが分かるのが 1 フレーム遅れ、開いた直後に位置がずれて見える

## 決定事項

起票消化 backlog-20261226 の委任の準備でオーナーが決めた (2026-12-26)。

- 項目が 0 件のときの 3 つの表示を、項目が並ぶはずの場所 (ルートのヘッダーとフッターの間) に、中身の一部として置く。残りの高さがあればその真ん中、足りなければヘッダーのすぐ下に置き、中身と一緒にスクロールさせる。両プラットフォームで同じ配置にする
- 公開 API は足さない。置き場を選ぶ設定も持たない
- ヘッダーもフッターも無い一覧の見え方 (上下の安全領域を除いた範囲の真ん中) は変えない
- 0 件の表示が出ている間、フッターは見えている範囲の下端まで下がる。出す表示が無い状態 (差し替えていない失敗・空・待機) では、今と同じくヘッダーのすぐ下にフッターを置く
- core/ADR-0024・0025 の一部改訂を認める。改訂の案は core/ADR-0039 (proposed)
- `ios-root-header-height-not-remeasured` の後に着手する (iOS で残りの高さを求めるのに、ヘッダーの高さが測り直されることが前提になるため)
- 見た目の正は、承認済みのモック `kasane/backlog-runs/backlog-20261226/artifacts/no-item-placeholder-overlaps-tall-header/`

文書に避け方を書くだけの案と、置き場を選ぶ設定を足す案を採らなかった理由は、core/ADR-0039 の Alternatives Considered に書いた。実例の追加 (2026-12-26、ソースの読み取り): 色しらべのライブラリ画面 (`../ColorAnalyzer/kmp/iosApp/iosApp/Library/LibraryRootView.swift`・`../ColorAnalyzer/kmp/androidApp/src/main/kotlin/jp/kamusoft/coloranalyzer/ui/library/LibraryRootScreen.kt`) は、空の説明をフッターに自作している。ページングを使う手元のアプリの 16 ファイルに、ライブラリの失敗 (0 件)・空の表示を使うものは無かった

- 自律決定 (ksn-autopilot、根拠: 優先順 1 — ヘッダーもフッターも無い一覧の見え方を変えない): ヘッダーもフッターも無い一覧で表示が収まる間は、今と同じく `contentPadding` で位置を動かさない。ヘッダーかフッターがある一覧では、中身の一部なので上下の `contentPadding` の内側に置く
- 自律決定 (ksn-autopilot、根拠: 優先順 2 — core/ADR-0025 の維持する部分): 残りの高さのうち安全領域に重なる分は、真ん中を求める範囲から除く
- 自律決定 (ksn-autopilot、根拠: 優先順 4): 横は今と同じく一覧の幅いっぱいを使い、左右の `contentPadding` では狭めない
- 自律決定 (ksn-autopilot、根拠: 優先順 2 — core/ADR-0021・0018): 0 件の一覧に項目が届いたとき、先頭を表示していれば先頭のまま、下へスクロールしていれば今の位置を保ち、表示のあった場所に項目を出す。Android は今、位置によらず先頭へ送る。表示を見るためにスクロールが要るようになるこの変更で、再試行のたびに先頭へ飛ぶようになるため直す
- 自律決定 (ksn-autopilot、根拠: 優先順 4): 承認済みモックとの照合は、Sample に画面を足さず、照合のためだけの画面を手元で作って撮る (両プラットフォームの Sample と文言・テスト・README の一覧に手を入れないため)
- 蒸留時に反映: concepts・core/core-model/collection-paging.md、core/styling/collection-layout.md、ios/architecture/paging-engine.md・collection-engine.md、android/architecture/paging-wrapper.md・compose-wrapper.md — 0 件の表示の置き場・タッチ・安全領域・余白・仕組みと「してはいけないこと」
- 蒸留時に反映: decisions・core/ADR-0039 — accepted 化と、core/ADR-0024・0025 の `amended-by`

## ADR 候補 (作成済み: core/ADR-0039 / 未起票: なし)

## 未決の論点

なし

## UI 素材

なし (見た目の正は `ui/mock/`)

## 変更級の推奨: M

1 つの能力 (ページングの表示) の中の、利用者に見える置き場の変更。公開 API は変えない。両プラットフォームの配置の仕組みに手を入れ、契約 (0 件の表示の置き場) が変わるため S ではない。能力を横断せず、データの形・外部連携も変えないため L ではない
