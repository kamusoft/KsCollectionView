# Verify 001: platform-placement-parity-check

- 対象: `git diff 2dc3ed4..HEAD` (HEAD = 7d17319)
- デルタスペック: collection-interaction (Requirement 2 / Scenario 15)、collection-layout (1 / 3)、image-loading (1 / 3)。計 Requirement 4 / Scenario 21。すべて MODIFIED

## 判定: VALID

❌ は 0 件 (✅ 20 / ⚠️ 1)。21 Scenario のすべてに実装とテストがあり、テストの期待値は THEN と一致する。弱いテストが 7 件ある (下の「弱いテスト」)。どれも、この change で動きを変えていない側のプラットフォームか、変えた側の一部の条件に限られる。

判定の基準: Scenario ごとに、動きを変えたプラットフォームでテストが GIVEN / WHEN / THEN を表していれば「一致」とし、変えていない側のテストの不足は「弱いテスト」に分けた。tasks.md 2.2 が Android の命令のテストを「内側に収まらない項目と末尾への命令」に絞っていること、不足の分の Android の動きを下の「一時的な確認」で確かめたことによる。両プラットフォームのテストを必須とみなすなら、「弱いテスト」の 1 は欠落に当たる。

## 対応表

略記 (パスはリポジトリルート基準):

- iOS 本体 `C` = `ios/Sources/KsCollectionView/KsCollectionViewController.swift`
- iOS テスト `T` = `ios/Tests/KsCollectionViewTests/KsScrollCommandTests.swift`、`N` = `ios/Tests/KsCollectionViewTests/KsNarrowContentPlacementTests.swift`
- Android 本体 `R` / `V` / `I` / `P` = `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/` の `KsScrollCommandReceiver.kt` / `KsCollectionView.kt` / `KsImage.kt` / `KsPagingDisplay.kt`
- Android テスト `AT` / `AN` / `AI` = `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/` の `KsCollectionViewInteractionTest.kt` / `KsNarrowContentPlacementTest.kt` / `KsImageTest.kt`

### collection-interaction: 命令は contentPadding の内側に合わせて着地する

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 上下で違う余白のある一覧で項目へ送る | iOS `C:2935` (位置)・`C:2919` (動きなし)・`C:2885` (動きあり)。Android `R:185`・`R:220`・`R:300` | iOS `T:41`・`T:59`。期待値: 先頭 = 上端から T、中央 = 内側の中央、末尾 = 下端から B。Android `AT:340` (40 / 60dp)・`AT:379`・`AT:596` | ✅ 一致 (Android は弱い: 2) |
| 固定の見出しのある一覧で先頭合わせにする | iOS `C:2935`。Android `R:220`・`R:300` | iOS `T:52` (余白 0 / 30 / 170 × 安全領域 0 / 47)・`T:59` (動きあり)・`T:298`。期待値: max(T, S + P)。Android `AT:421`・`KsCollectionViewGroupingTest.kt:673`・`:690`・`KsCollectionViewSafeAreaTest.kt:117` | ✅ 一致 |
| 内側に収まらない高さの項目 | iOS `C:2824` (自前で進める条件)・`C:2935`。Android `R:246` | iOS `T:41`・`T:59` (画面の外から動きあり)・`T:72` (余白なし・一部が見えている)。Android `AT:395`・`AT:421`。期待値: 先頭合わせと同じ位置 | ✅ 一致 |
| 末尾への命令 | iOS `C:2781`・`C:2935` (`lastItem`)。Android `R:135` (`isContentEnd`)・`R:246` | iOS `T:83`・`T:41`・`T:59`。期待値: 最後の項目の下端 = 下端から B。Android `AT:439` (高い項目・高いフッター)。収まる高さは `KsCollectionViewGroupingTest.kt:702`・`KsEmptyDisplayTest.kt:605` (余白なし) | ✅ 一致 |
| 画面の外で高さの変わったヘッダーのある一覧で先頭へ送る | iOS `C:2824` (標準に任せない)・`C:2935` (`contentTop`)。Android `R:128` (変更なし) | iOS `T:98`。期待値: 表示位置 0、最初の項目 = T + 420。Android のテストは無い | ✅ 一致 (Android は弱い: 1) |
| 端で止まる位置 | iOS `C:2935` (`clampedVerticalOffset`)。Android は一覧の標準の範囲 | iOS `T:41` (項目 1 を中央・末尾、299 を先頭、298 を中央)・`T:116` (短い一覧)。Android `AT:528` (余白なし・末尾側だけ) | ✅ 一致 (Android は弱い: 3) |
| 無効な命令 | iOS `C:2781` (先の命令をやめる前に抜ける)。Android `V:440` 付近 (`target == null` は `running` を止めない) | iOS `T:583` (動いている間)・`KsCollectionScenarioTests.swift:271`・`KsScrollControllerTests.swift:14`。Android `AT:312`・`AT:659`・`AT:673` | ✅ 一致 (両方とも弱い: 4) |
| Requirement — Side Effects | iOS は表示位置の変化からの `evaluatePaging` (`C:476`・`C:2567`)、Android は表示範囲からの `pagingRequester` (`V:557`)。この change は条件と回数を変えていない | - | ✅ 列挙 (次ページ要求) に収まる |

### collection-interaction: 命令のアニメーションは一方向で着地する

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 動きの向き | iOS `C:2885`・`ios/Sources/KsCollectionView/KsCommandScroll.swift`。Android `R:185` (向きと同じ残差だけ詰める) | iOS `T:59` (途中の位置が 5 を超える・逆向き 1pt 未満)。Android `AT:549`・`AT:573`・`AT:596`・`AT:439` | ✅ 一致 |
| 動いている間の更新 | iOS `C:2885` (毎フレーム求め直す)・`C:1240` 付近 (差分を動かさない)・`C:1314` | iOS `T:129` (6 種、着いた直後と落ち着いた後)・`T:171`・`T:203`・`T:272`・`T:298` | ⚠️ deviation 記録済み (差し替えの動きを付けずに当てる)。着地は一致 |
| 行き先が消える | iOS `C:2879` | iOS `T:311`。期待値: 更新の時点の位置から 150pt 以内 | ✅ 一致 |
| 端に留める差し替えが優先される | iOS `C:1228` 付近・`C:1394`・`C:1409` | iOS `T:329` (ページングなし / 終端)・`T:348`・`T:369`・`T:392` (先頭) | ✅ 一致 |
| 端に留めない差し替え | iOS `C:1342` (端の判定)・`KsCommandScrollDestination.swift` (`lastItem`) | iOS `T:404`。期待値: 命令の時点の最後の項目の下端 = 下端から B | ✅ 一致 |
| 取り直しの結果が優先される | iOS `C:1394`・`C:2699` | iOS `T:419` (違う配列 / 同じ配列)・`T:433` (Pull to Refresh) | ✅ 一致 |
| 続けて出した命令 | iOS `C:2808`。Android `V:445` 付近 (`running?.cancel()`) | iOS `T:583`。Android `AT:494` | ✅ 一致 (Android は弱い: 4) |
| 列数の変化と同時の命令 | iOS `C:2967`・`C:1868` (`isAwaitingReflow`) | iOS `T:477` (塊が変わる 3 列 / 変わらない 4 列)・`T:499` (一覧の大きさ) | ✅ 一致 |
| Requirement — Side Effects | 上の Requirement と同じ経路。ほかに残る変更は、表示位置と内部の控えだけ | - | ✅ 列挙 (次ページ要求) に収まる |

### collection-layout: 枠より狭いヘッダー・フッター・見出しは水平の中央に現れる

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 狭い中身 | Android `V:1094` (`KsFullSpanBox`)・`P:97`。iOS は変更なし (`KsRootSupplementaryPlacement.swift`・`C:889`・`C:899` 付近) | Android `AN:66` 付近 `narrowContentIsCentered` (7 構成)。期待値: 中央 130dp (範囲 10〜250dp)。iOS `N:32` (ページングあり / なし) | ✅ 一致 (iOS は弱い: 5) |
| 幅いっぱいの中身 | 同上。中身に幅を足さない | Android `AN` の `wideContentFillsTheRange` (`fillMaxWidth` / `BoxWithConstraints`)。期待値: 10〜250dp。iOS `KsPagingDisplayTests.swift:107` (フッター)・`KsRowContentPlacementTests.swift:57` | ✅ 一致 (iOS は弱い: 5) |
| ページングの表示とフッター | Android `P:97`。iOS は変更なし (`KsPagingFooterStack.swift`) | Android `narrowContentIsCentered` の失敗・終端の構成 (中央と縦の並び)。iOS `KsPagingDisplayTests.swift:107` | ✅ 一致 (iOS は弱い: 5) |
| Requirement — Side Effects | 置き方の指定だけ | - | ✅ なし |

### image-loading: 画像の代わりに渡した表示は枠の中央に現れる

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 小さい読み込み中の表示 | Android `I:116`・`I:213`・`I:340`。iOS は変更なし (`KsImage.swift:92`・`KsImageDeferredLoad.swift:36`) | Android `AI:1312` (取得・先読み待ち・高さ未定)。iOS `N:47` (取得だけ) | ✅ 一致 (iOS は弱い: 6) |
| 小さい失敗の表示 | 同上 | Android `AI:1312` (取得・先読み待ち・同梱)。iOS `N:47` (同梱だけ) | ✅ 一致 (iOS は弱い: 6) |
| 枠の大きさ | 同上。中身を枠まで広げない。同梱の画像そのものは左上のまま (`I:506` 付近・`I:532`) | Android `AI:1312` (小さい / 枠いっぱい × 決めた枠 / 与えない枠)・`KsImageShownFrameTest.kt:216` (画像そのものの位置)。期待値: 100 × 60dp、与えない枠は中身の 20 × 10dp。iOS `N:47` (枠の高さ 60) | ✅ 一致 (弱い: 7) |
| Requirement — Side Effects | 置き方の指定だけ | - | ✅ なし |

## 弱いテスト (❌ にしない)

1. 画面の外で高さの変わったヘッダーのある一覧で先頭へ送る (Android): この Scenario を表す Android のテストが 1 つも無い。Scenario はプラットフォームを限っていない。動きは一時的な確認で正しかった。足すなら 1 件で足りる
2. 上下で違う余白のある一覧で項目へ送る (Android): 余白のあるテスト (`AT:340`) は高さの揃った項目だけで、不揃いのテスト (`AT:596`) は余白が無く、着地の位置を「表示されている」だけで見る。後ろ向きの命令・ヘッダーとフッターとの組み合わせも無い
3. 端で止まる位置 (Android): 上下の余白のある一覧、先頭の側、中身の短い一覧のテストが無い
4. 無効な命令・続けて出した命令: Android は、命令が動いている途中に次の命令・存在しない ID の命令を出すテストが無い (`AT:494` は 2 つを同時に出し、余白も無い)。iOS は、接続を解除した後のコントローラへ命令を出すテストが無い (`KsScrollController.detach` を通すのは破棄の経路だけ)
5. collection-layout の 3 Scenario (iOS): 右から左の言語、見出しの固定なし、狭いフッターと失敗・終端の表示が並ぶ構成、幅いっぱいのルートのヘッダーと見出しの横の位置を、一覧に載せて見るテストが無い。iOS の本体はこの change で変えていない
6. 小さい読み込み中・失敗の表示 (iOS): 先読みの完了を待つ経路、取得の失敗、枠の高さが決まらない構成のテストが無い。iOS の本体はこの change で変えていない
7. 枠の大きさ: 成功の状態の枠の大きさと、一覧の行の中での行の高さを、代わりの表示と比べるテストが無い (Android は一覧の外の縦の並びで確かめている)

このほか、`T:311` (行き先が消える) の許容差 150pt は「その場で止まる」に対して広い。先頭や末尾へ飛ばないことは表せている。余白が無く標準の動きに任せる命令の動きありの着地は、ホストアプリの無いテストで動かないため、`evidence/runtime-check.md` の 1 だけで確かめている。

## 一時的な確認 (Android)

弱いテストの 1〜4 の Android の動きを、android/ を作業ツリーの外へ写し、一時的なテスト 4 件で確かめた (写しは削除済み。作業ツリーには足していない)。4 件とも成功。

| 確認 | 条件 | 結果 |
|---|---|---|
| 不揃いな項目への着地 | 120 件、余白 0/0・30/50・120/90dp、見出しの固定あり / なし、前向き・後ろ向き、3 つの位置、動きあり / なしの計 216 通り | 動きなしは全件 1dp 以内。動きありは最大 50dp のずれが残り、4.5dp を超えるずれはすべて進む向きと逆の分 (spec が残してよいとするもの) |
| 画面の外で 80 → 420dp になったヘッダー | 余白あり / なし、動きあり / なし | 上端とヘッダーの全体が見える |
| 端で止まる位置 | 余白 40 / 60dp、先頭側・末尾側、4 件の短い一覧 | 端で止まり、余分な空白なし |
| 動いている途中の命令 | 存在しない ID / 別の項目 | 先の行き先に着く / 最後の命令の位置に着く |

## 追加検査

- tasks.md: 1.1〜4.2 のチェックは対応表・`ui/brief.md`・`evidence/runtime-check.md`・公開のドキュメントコメントの差分と合い、虚偽なし。4.3 は、この検証の後に流すため未完了で正しい
- 逆流検査: proposal.md・design.md・specs/・ui/mock/ は 2dc3ed4 以降に変更なし。tasks.md はチェックだけ、ui/brief.md は「照合結果」の追記だけ
- 未記録乖離: なし
- 付随修正: 3 件とも deviation.md に記録があり、テストがある (`T:539`・`T:569`・`T:462`)。Scenario に直接対応しないほかの変更 (画面に載っていない一覧への命令・ステータスバーのタップ・並べ替えの開始でやめる) は design.md の表にある (`T:652`・`T:598`)
- 旧挙動のテスト: 変更前の位置を表明するテストは残っていない (全件が成功し、`contentPadding` と命令を組み合わせた既存のテストに食い違う期待値が無い)
- UI: ui/brief.md に承認モックの記録 (2026-12-26 承認) と照合結果がある。照合は自動で、オーナーは未確認。見出しの帯の約 4dp の差も書かれている
- 未判定: 体感ゲート (実機) はオーナーへの申し送り

## テストの結果

| 系統 | 結果 | 実行 |
|---|---|---|
| iOS 本体 (iOS 27.0) | 641 件 / 失敗 0 | 呼び出し元の結果を使った (この検証では流していない) |
| iOS 本体 (iOS 17.5、`KsScrollCommandTests` と `KsNarrowContentPlacementTests`) | 33 件 / 失敗 0 | 同上 |
| Android 本体 全件 | 545 件 / 失敗 0 | 同上 |
| Android の関連 7 クラス (Interaction・NarrowContentPlacement・Image・ImageShownFrame・Grouping・SafeArea・EmptyDisplay) | 163 件 / 失敗 0 | この検証で実行 |

## spec への所見 (書き換えていない)

- 「画面の外で高さの変わったヘッダーのある一覧で先頭へ送る」は、proposal と design が iOS の変更として扱っているが、Scenario にはプラットフォームの限定が無い
