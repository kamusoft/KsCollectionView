# Exploration: no-item-placeholder-overlaps-tall-header

## 課題 / 動機

起票元: ../KsAppKMP/kasane/changes/archive/2026-11-08-api-client-file-storage/deviation.md

KsAppKMP のリファレンスアプリの「API (ファイル)」のデモ (両 OS) は、説明・容量・アップロードの操作・並べ替えなど、画面の大半を占める背の高い中身を一覧のヘッダーに置き、画面全体を 1 つの一覧としてスクロールさせている (KsCollectionView 0.1.0-beta.3)。項目が無いときの 3 つの表示 (最初の読み込み中・失敗・空) は、表示範囲の真ん中に重なって手前に出るため、ヘッダーの中の操作や知らせを隠した。最初の読み込み中の表示を渡さない (Android は `KsPaging` の `loadingPlaceholder` が null、iOS は `pagingLoadingPlaceholder` を付けない) と、既定の待ちの印が同じ場所に重なる。KsAppKMP の ksn-autopilot の起票消化 (backlog-20261108、2026-11-08) の提案のレビューと実装中に見つかった。

ふるまいは利用者向けの手引きのとおりで、不具合ではない。kscollectionview-android と kscollectionview-ios の `references/paging.md` の「出る場所」の表に、「項目の代わりに、表示範囲の真ん中に重ねます。ヘッダーとフッターは、項目が無くても表示されます。重なったときは、この表示が手前になります」とある。

KsAppKMP 側の扱い: 項目が無いときの 3 つの表示を使わず、行が無いときの状態の表示をアプリが作ってヘッダーの末尾に置いた。既定の待ちの印が出ないよう、最初の読み込み中の表示には空の中身を渡した (`../KsAppKMP/apps/reference/androidApp/src/main/kotlin/jp/kamusoft/app/reference/ui/api/ApiFileDemoScreen.kt` は空の Composable、`../KsAppKMP/apps/reference/iosApp/iosApp/Views/Api/ApiFileDemoContent.swift` は `EmptyView`)。

提案する対応 (判断は KsCollectionView に委ねる): 背の高いヘッダーと組む一覧のために、項目が無いときの表示をヘッダーの下 (コンテンツの流れの中) に置く選択肢を持つか、今の重ねる形のまま、手引きに「背の高いヘッダーと組むときの作り方」と「既定の待ちの印を出さない書き方」を足す。

## 検討した選択肢 (却下案と理由を含む)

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

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

- 未探索 (簡易起票)
- 項目が無いときの表示の置き場 (表示範囲の真ん中に重ねる / ヘッダーの下に置く) を選べるようにするか、今の形のまま手引きで扱うか
- 既定の待ちの印を出したくないときの書き方 (空の中身を渡す) を手引きに書くか、印を出さない指定を足すか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定
