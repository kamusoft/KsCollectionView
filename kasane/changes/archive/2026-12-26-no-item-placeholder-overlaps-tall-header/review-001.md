# レビュー結果: no-item-placeholder-overlaps-tall-header (001 回目)

**日付**: 2026-12-26
**判定**: CHANGES_REQUESTED

## サマリー

置き場の計算は両プラットフォームで proposal の表と一致し、切り替わりの位置の保ち方も筋が通っている。承認モックとの照合でも食い違いは無かった。
一方、iOS では 0 件の表示を補助ビューの背面へ移したため、大きい `contentPadding` の枠と重なると再試行を押せない (Major 1 件)。ほかに、iOS で取り直しの後に先頭を表示する既存の動きが、0 件のままの更新でだけ打ち消される点と、Android で高さを先に答えられない表示の扱い、テストの不足がある。

このレビューではビルド・テスト・端末の実行をしていない (全件の実行が別に進行中のため)。指摘はコードの読解に基づき、実行しないと確定しないものには「未確認」と書いた。

## 照合した規約

- ソースコメント規約 (always)
- テスト実行規約 (テストの追加)
- 実行時挙動の検証規約 (スクロールとタイミングが絡む直し)
- スクロール性能の体感ゲート、iOS 性能検証の手順、Android 性能検証の手順 (レイアウト経路・高さの補間に触れる変更。体感ゲートは未判定としてオーナーへ申し送る方針)
- lessons/code-review の L-001、L-002

ロードしたスキル: ksn-review、ksn-verify (用途キーのスキルは空)
相手の拠り所: 節なし

## 確認した観点

- 仕様充足: デルタスペックの全 Scenario との対応 (`verify-001.md`)、tasks.md の虚偽チェック、足場の書き換え、deviation.md
- 配置の計算: 両プラットフォームの式とテストの期待値の突き合わせ (ヘッダー / フッターの有無、安全領域、余白、ちょうど収まる境目)
- iOS: レイアウトの無効化、フッターの枠のずらし、差分の適用との順序、位置の保ち方、重なりとタッチ、毎フレーム通る処理
- Android: 構成表の数え方、行の並べ方、測る高さの上限、位置の保ち方、フッターの動きの止め方、高さの補間の直し
- テスト: 新旧のテストの重なり、旧い表明の残り、収束の待ち方
- ADR との整合: core/ADR-0006・0021・0023・0024・0025
- 公開のドキュメントコメント、コメント規約 (lint 3 種は違反 0 件)
- 視覚照合: 承認モック 4 枚と `ui/verification/` の両プラットフォーム 8 枚。配置と色は一致
- 入力検証・認証・機密情報: 該当なし

## 指摘事項

### 🟠 Major: iOS で、余白の枠と重なった 0 件の表示の再試行を押せない (実行は未確認)

**該当箇所**: `ios/Sources/KsCollectionView/KsCollectionViewController.swift:2209`、`ios/Sources/KsCollectionView/KsEmptyDisplayPlacement.swift:382`

**問題点**:
ヘッダーもフッターも無い一覧では、表示が収まる間は `contentPadding` を見ずに真ん中へ置く。一方、`contentPadding` の上下は補助ビューの枠として場所を取る (ページングを付けた一覧はフッターの枠を常に置き、上の余白があればヘッダーの枠も置く)。このため、余白が大きいと表示と枠が重なる。

この変更は、表示の入れ物の `zPosition` をやめ、`insertSubview(_:at: 0)` で一覧の最背面に置いた。`KsHostingSupplementaryView` は自分に当たったタッチを通さないので、重なった部分のタッチは余白の枠が受け、再試行に届かない。変更前は最前面だったので押せた。

- 重なる条件は、余白が「(安全領域を除いた高さ - 表示の高さ) / 2 + その側の安全領域」を超えるとき。例: 高さ 390 の横向き・下の安全領域 21・表示の高さ 140 なら、下の余白が約 135 を超えると表示の下側 (再試行がある側) から重なる
- 下端に浮かせたパネルを避けて下の余白を大きく取る使い方は、core/ADR-0025 の Context が想定している
- 要件「0 件の表示の中の操作 (再試行など) (中略) 行える (SHALL)」に反する。Android は余白が要素ではないため、この重なりが起きない
- `backgroundView` に置くと補助ビューの背面になって再試行を押せない、という同じ型の注意が `kasane/concepts/ios/architecture/paging-engine.md:54` にある

**再現の手順 (未確認)**: 高さ 800 の一覧に `contentPadding` の下 500、ヘッダー / フッターなし、状態は失敗、高さ 60 の表示を置く。表示の中央を `window.hitTest` で調べると、`pagingPlaceholderView` の子孫ではなくフッターの枠が返る見込み。

**推奨修正**: 重なりうるのは中身の無い余白の枠だけなので、次のどちらかにする。(a) 表示の入れ物を補助ビューより手前に戻す (入れ物は中身の外のタッチを通すので、ヘッダー / フッターの操作は妨げない。スクロールインジケータとの前後は別に確かめる)。(b) 余白だけの枠と、枠の中の余白の部分がタッチを受けないようにする。どちらでも、上と下の余白が表示に重なる場合の当たり判定のテストを足す。

### 🟡 Minor (優先度高): iOS で、0 件のままの取り直しの後に先頭を表示する動きが打ち消される (実行は未確認)

**該当箇所**: `ios/Sources/KsCollectionView/KsCollectionViewController.swift:382`、`:1278`、`:2274`

**問題点**:
配列が同じで状態が取り直し中から抜ける更新では、`showContentTopIfRefreshEnded` が先頭へ送る。0 件のままの更新では、その直後に `keepContentOffsetWhileEmpty(previousOffset, ...)` が走り、更新前の位置へ戻す。

- 起きる場面: 見えている範囲より高いヘッダーがあり、取り直しの間に下へスクロールしていて、結果も 0 件 (または失敗)
- Pull to Refresh では内部の状態も食い違う。`scrollToContentTopAfterReplacement` が `pullRefreshShowedContentTop` を立てた後に位置が戻るため、`finishPullRefresh` は「先頭を表示済み」とみなして送り直さない。VM が状態を取り直し中にしない書き方なら終了時に先頭へ送られるので、VM の書き方で着地が変わる
- 取り直しの結果が同じ中身でも先頭を表示する契約 (`kasane/concepts/core/core-model/collection-paging.md:213`、core/ADR-0021 の実装) が、0 件でだけ変わる。deviation.md に記録は無い

デルタスペックは「それ以外の置き直しでは、スクロールした位置を保つ」とも「直前の状態が取り直し中・Pull to Refresh の間のときの置き方は変わらない」とも書いており、この場面をどちらに読むかが決まっていない。Android は変更の前後とも位置を保つ。

**再現の手順 (未確認)**: ヘッダー 1,000・0 件・状態は取り直し中で 310 までスクロールし、0 件のまま終端に更新する。変更前は 0、変更後は 310 になる見込み。

**推奨修正**: 既存の契約を保つなら、先頭へ送った更新では `keepContentOffsetWhileEmpty` を呼ばない。位置を保つほうを選ぶなら、`pullRefreshShowedContentTop` を立てないようにそろえ、deviation.md に記録する。どちらでもテストを 1 件足す。

### 🟡 Minor: Android で、高さを先に答えられない表示を `fillMaxSize` にすると、残りの高さに収まらない

**該当箇所**: `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsEmptyDisplay.kt:161`、`android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsPaging.kt:44`

**問題点**:
自然な高さを答えられない中身 (`BoxWithConstraints`・`LazyColumn` などを含むもの) には、残りの高さではなく安全領域を除いた一覧の高さを上限として渡す。このため、`BoxWithConstraints(Modifier.fillMaxSize())` のような表示は、ヘッダーかフッターがあると残りの高さを超え、フッターが画面の外へ出て一覧がスクロールする。

公開のドキュメントコメントは「`Modifier.fillMaxSize()` を付けた表示は、残りの高さいっぱいに広がります」と例外なく書き、proposal の Impact も同じ約束をしている。この選び方の理由はコメントに無く、テスト (`fillingAndScrollableDisplaysFitRemainingSpace`) は高さ 60dp の `BoxWithConstraints` しか見ていない。

**推奨修正**: 自然な高さが分からないときの上限も残りの高さにする (残りが無いときだけ今の値に落とす) か、今の選び方を保つなら、理由をコメントに書き、例外を公開のドキュメントコメントに書く。`fillMaxSize` の `BoxWithConstraints` のテストを足す。

### 🟡 Minor: Scenario「出す表示が無い状態」の失敗と終端で、フッターの位置を確かめるテストが無い

**該当箇所**: `ios/Tests/KsCollectionViewTests/KsEmptyDisplayTests.swift:59`、`android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsEmptyDisplayTest.kt:118`

**問題点**: Scenario の前提は「失敗と空を差し替えていない一覧」で、待機・失敗・終端のどれでもフッターがヘッダーの直後に来ることを求める。新しいテストは 3 つの表示をすべて差し替えた一覧で、待機だけを見ている。既存の `test失敗と終端と空は既定では何も出ない` と `failedEndReachedAndEmptyShowNothingByDefault` は、0 件のときのフッターの位置を見ていない。

**推奨修正**: 差し替えない一覧 (ヘッダーとフッターあり) で、待機・失敗・終端のフッターの位置を確かめる。Android は既存の `failedEndReachedAndEmptyShowNothingByDefault` に表明を足せば足りる。

### 🔵 Suggestion: 片方のプラットフォームでしか確かめていない振る舞いがある

**該当箇所**: `ios/Tests/KsCollectionViewTests/KsEmptyDisplayTests.swift:230`、`android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsEmptyDisplayTest.kt:269`

**問題点**:
- iOS: 状態だけの変化でフッターが「途中の位置を経ずに」移ることを見ていない (最終の位置だけを待つ)。Android は 1 フレームずつ見ている
- Android: ヘッダーの高さを、ヘッダーの内側の状態だけで変える場合を見ていない (高さは一覧の外側で読んでいる)
- 両方: 中身の無い差し替え (`EmptyView` / 何も描かない Composable) が場所を取ることは、計算のテストにしか無い

**推奨修正**: 既存のテストに表明や場合を足す。

### 🔵 Suggestion: 付随修正の記録の形とテストの置き場

**該当箇所**: `deviation.md:3`、`android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsEmptyDisplayTest.kt:303`

**問題点**: 高さの補間の直しは、同梱の条件 (局所的、公開 API に触れない、テスト 1 件で担保) に収まっている。ただし、行に `[付随修正]` の印と日付が無く、蒸留で種別を見分けにくい。

**推奨修正**: 記録を `- [付随修正] <箇所>: ... (YYYY-MM-DD)` の形にする。

### 🔵 Suggestion: 使われなくなったテストの補助が残っている

**該当箇所**: `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsPagingDisplayTest.kt:333`

**問題点**: 旧い置き場のテストを消したため、`performClickAt` の呼び出し元が無い。`Offset`・`click`・`performTouchInput` の import も、この補助だけが使っている。

**推奨修正**: 補助と import を消す。

## 未確認の疑い

指摘にするだけの根拠が無く、実行して確かめる必要があるもの。

1. **iOS の、高さが伸び縮みする 0 件の表示**: 入れ物の高さは `systemLayoutSizeFitting` で測り、中身は上端だけを固定して固有の大きさで描く (変更前は中央で固定していた)。両者が違う値を返す中身では、真ん中からずれる。確かめ方: 空の表示に `ContentUnavailableView`、`.frame(maxHeight: .infinity)` の `VStack`、`ScrollView` を置き、変更の前後で位置を比べる。既存と新規のテストは高さが固定の中身しか使っていない
2. **iOS の、項目が無くなるときの動き**: 差分の適用のアニメーションと、位置を末尾へ合わせる 0.3 秒のアニメーションが重なる。テストは最終の位置だけを見ており、過程の記録は無い (L-002)。確かめ方: 高いヘッダーの一覧を 2,000 まで送って配列を空にし、録画で行き過ぎや戻りが無いかを見る
3. **スクロール性能の体感ゲート**: 未判定。オーナーへの申し送りの対象。0 件の表示を出している間だけ、iOS はスクロールの毎フレームで中身の高さを測り直す

## アクションプラン

1. Major の、iOS の重なりとタッチを直し、余白が重なる場合のテストを足す
2. 取り直しの後の位置を、直すか deviation.md に記録するかを決め、テストを足す
3. Android の高さの上限を直すか、例外を文書に書く
4. Scenario「出す表示が無い状態」のテストを足す
5. 残りの Suggestion と、未確認の疑い 1・2 を確かめる
