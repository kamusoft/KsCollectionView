# Verify 002: platform-placement-parity-check

- 対象: `git diff 2dc3ed4..HEAD` (HEAD = f9c1126)。前回 (`verify-001.md`、HEAD = 7d17319) からの差分 `7d17319..f9c1126` を読み、対応表を今の HEAD に合わせて出し直した
- デルタスペック: collection-interaction (Requirement 2 / Scenario 15)、collection-layout (1 / 3)、image-loading (1 / 3)。計 Requirement 4 / Scenario 21。すべて MODIFIED

## 判定: VALID

❌ は 0 件 (✅ 20 / ⚠️ 1)。前回からの修正で崩れた対応は無い。弱いテストは 8 件 (前回の 7 件のうち 2 件は一部が埋まり、1 件増えた)。

判定の基準は前回と同じ: Scenario ごとに、動きを変えたプラットフォームでテストが GIVEN / WHEN / THEN を表していれば「一致」とし、変えていない側のテストの不足は「弱いテスト」に分ける。

## 前回からの差分と、対応への影響

| 変更 | 影響する Scenario | 結果 |
|---|---|---|
| iOS 本体: 命令の途中に見えている行を保つ処理 (`C:1311`) を、差分の適用の中から、`update` の全体 (`C:283` で控え、`C:411` でずらす) と塊の組み直し (`C:1438`・`C:1445`) へ移した | 動いている間の更新・動きの向き | 一致のまま。ずらすのは表示位置だけで、行き先は次のフレームで求め直す (`C:2888`)。着地は `T:129`・`T:272` が確かめている |
| 同上 | 行き先が消える・端に留める差し替え・取り直しの結果 | 一致のまま。どれも、ずらす処理の前に命令をやめている (`C:282`・`C:1240`・`C:1396`)。やめた後は `C:1314` で何もしない |
| iOS 本体: 行き先を通り越すずらしを、1 画面以内なら許した (`C:1324` 付近) | 動きの向き | 一致のまま。通り越すのは、見えている行から見て行き先が反対側へ移ったときだけで、spec の「向きを変えてよい」に収まる |
| iOS テスト: `T:272` を追加 (余白・行間・固定の見出しのあるグループの追加・追加と行の高さ × 上へ / 下へ) | 動いている間の更新 | 対応表に足した |
| Android テスト: `AT:395`・`AT:418` を追加。Android 本体の変更なし | 上下で違う余白のある一覧で項目へ送る・画面の外で高さの変わったヘッダー | 対応表に足した |

表の行のうち、内容が変わったのは上の 3 Scenario (動いている間の更新・上下で違う余白・画面の外で高さの変わったヘッダー)。ほかは行番号の更新だけ。collection-layout と image-loading の行は、本体もテストも変わっていないため前回のまま。

## 対応表

略記 (パスはリポジトリルート基準):

- iOS 本体 `C` = `ios/Sources/KsCollectionView/KsCollectionViewController.swift`
- iOS テスト `T` = `ios/Tests/KsCollectionViewTests/KsScrollCommandTests.swift`、`N` = `ios/Tests/KsCollectionViewTests/KsNarrowContentPlacementTests.swift`
- Android 本体 `R` / `V` / `I` / `P` = `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/` の `KsScrollCommandReceiver.kt` / `KsCollectionView.kt` / `KsImage.kt` / `KsPagingDisplay.kt`
- Android テスト `AT` / `AN` / `AI` = `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/` の `KsCollectionViewInteractionTest.kt` / `KsNarrowContentPlacementTest.kt` / `KsImageTest.kt`

ディレクトリの無いテストの名前は、同じプラットフォームの上のテストと同じ場所にある。

### collection-interaction: 命令は contentPadding の内側に合わせて着地する

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 上下で違う余白のある一覧で項目へ送る | iOS `C:2938` (位置)・`C:2922` (動きなし)・`C:2888` (動きあり)。Android `R:185`・`R:220`・`R:300` | iOS `T:41`・`T:59`。期待値: 先頭 = 上端から T、中央 = 内側の中央、末尾 = 下端から B。Android `AT:395` (高さが不揃い、40 / 60dp、前向き・後ろ向き、3 つの位置、動きなし)・`AT:340`・`AT:379`・`AT:640` | ✅ 一致 (Android は弱い: 2) |
| 固定の見出しのある一覧で先頭合わせにする | iOS `C:2938`。Android `R:220`・`R:300` | iOS `T:52` (余白 0 / 30 / 170 × 安全領域 0 / 47)・`T:59` (動きあり)・`T:344`。期待値: max(T, S + P)。Android `AT:465`・`KsCollectionViewGroupingTest.kt:673`・`:690`・`KsCollectionViewSafeAreaTest.kt:117` | ✅ 一致 |
| 内側に収まらない高さの項目 | iOS `C:2827` (自前で進める条件)・`C:2938`。Android `R:246` | iOS `T:41`・`T:59` (画面の外から動きあり)・`T:72` (余白なし・一部が見えている)。Android `AT:439`・`AT:465`。期待値: 先頭合わせと同じ位置 | ✅ 一致 |
| 末尾への命令 | iOS `C:2784`・`C:2938` (`lastItem`)。Android `R:135` (`isContentEnd`)・`R:246` | iOS `T:83`・`T:41`・`T:59`。期待値: 最後の項目の下端 = 下端から B。Android `AT:483` (高い項目・高いフッター)。収まる高さは `KsCollectionViewGroupingTest.kt:702`・`KsEmptyDisplayTest.kt:605` (余白なし) | ✅ 一致 |
| 画面の外で高さの変わったヘッダーのある一覧で先頭へ送る | iOS `C:2827` (標準に任せない)・`C:2938` (`contentTop`)。Android `R:128` (変更なし) | iOS `T:98`。期待値: 表示位置 0、最初の項目 = T + 420。Android `AT:418`。期待値: ヘッダーの上端 = 40dp、最初の項目 = 40dp + ヘッダーの高さ | ✅ 一致 (Android は弱い: 1) |
| 端で止まる位置 | iOS `C:2938` (`clampedVerticalOffset`)。Android は一覧の標準の範囲 | iOS `T:41` (項目 1 を中央・末尾、299 を先頭、298 を中央)・`T:116` (短い一覧)。Android `AT:572` (余白なし・末尾側だけ) | ✅ 一致 (Android は弱い: 3) |
| 無効な命令 | iOS `C:2784` (先の命令をやめる前に抜ける)。Android `V:440` 付近 (`target == null` は `running` を止めない) | iOS `T:629` (動いている間)・`KsCollectionScenarioTests.swift:271`・`KsScrollControllerTests.swift:14`。Android `AT:312`・`AT:703`・`AT:717` | ✅ 一致 (両方とも弱い: 4) |
| Requirement — Side Effects | iOS は表示位置の変化からの `evaluatePaging` (`C:478`・`C:2570`)、Android は表示範囲からの `pagingRequester` (`V:557`)。この change は条件と回数を変えていない | - | ✅ 列挙 (次ページ要求) に収まる |

### collection-interaction: 命令のアニメーションは一方向で着地する

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 動きの向き | iOS `C:2888`・`ios/Sources/KsCollectionView/KsCommandScroll.swift`。Android `R:185` (向きと同じ残差だけ詰める) | iOS `T:59` (途中の位置が 5 を超える・逆向き 1pt 未満)。Android `AT:593`・`AT:617`・`AT:640`・`AT:483` | ✅ 一致 |
| 動いている間の更新 | iOS `C:2888` (毎フレーム求め直す)・`C:1242` 付近 (差分を動かさない)・`C:283`・`C:411`・`C:1311` (見えている行を保つ)・`C:1438`・`C:1445` (塊の組み直し) | iOS `T:129` (6 種、着いた直後と落ち着いた後)・`T:171`・`T:203`・`T:272`・`T:318`・`T:344`。期待値: 新しい値で求めた位置から 0.6pt 以内 | ⚠️ deviation 記録済み (差し替えの動きを付けずに当てる)。着地は一致 (弱い: 8) |
| 行き先が消える | iOS `C:282`・`C:2882` | iOS `T:357`。期待値: 更新の時点の位置から 150pt 以内 | ✅ 一致 |
| 端に留める差し替えが優先される | iOS `C:1230` 付近・`C:1395`・`C:1410` | iOS `T:375` (ページングなし / 終端)・`T:394`・`T:415`・`T:438` (先頭) | ✅ 一致 |
| 端に留めない差し替え | iOS `C:1343` (端の判定)・`ios/Sources/KsCollectionView/KsCommandScrollDestination.swift` (`lastItem`) | iOS `T:450`。期待値: 命令の時点の最後の項目の下端 = 下端から B | ✅ 一致 |
| 取り直しの結果が優先される | iOS `C:1395`・`C:2702` | iOS `T:465` (違う配列 / 同じ配列)・`T:479` (Pull to Refresh) | ✅ 一致 |
| 続けて出した命令 | iOS `C:2811`。Android `V:445` 付近 (`running?.cancel()`) | iOS `T:629`。Android `AT:538` | ✅ 一致 (Android は弱い: 4) |
| 列数の変化と同時の命令 | iOS `C:2970`・`C:1871` (`isAwaitingReflow`) | iOS `T:523` (塊が変わる 3 列 / 変わらない 4 列)・`T:545` (一覧の大きさ) | ✅ 一致 |
| Requirement — Side Effects | 上の Requirement と同じ経路。前回からの修正で足した動きは、表示位置を動かすことだけ | - | ✅ 列挙 (次ページ要求) に収まる |

### collection-layout: 枠より狭いヘッダー・フッター・見出しは水平の中央に現れる

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 狭い中身 | Android `V:1094` (`KsFullSpanBox`)・`P:97`。iOS は変更なし (`ios/Sources/KsCollectionView/KsRootSupplementaryPlacement.swift`・`C:891`・`C:901` 付近) | Android `AN:67` (7 構成)。期待値: 中央 130dp (範囲 10〜250dp)。iOS `N:32` (ページングあり / なし) | ✅ 一致 (iOS は弱い: 5) |
| 幅いっぱいの中身 | 同上。中身に幅を足さない | Android `AN:84` (`fillMaxWidth` / `BoxWithConstraints`)。期待値: 10〜250dp。iOS `KsPagingDisplayTests.swift:107` (フッター)・`KsRowContentPlacementTests.swift:57` | ✅ 一致 (iOS は弱い: 5) |
| ページングの表示とフッター | Android `P:97`。iOS は変更なし (`ios/Sources/KsCollectionView/KsPagingFooterStack.swift`) | Android `AN:67` の失敗・終端の構成 (中央と縦の並び)。iOS `KsPagingDisplayTests.swift:107` | ✅ 一致 (iOS は弱い: 5) |
| Requirement — Side Effects | 置き方の指定だけ | - | ✅ なし |

### image-loading: 画像の代わりに渡した表示は枠の中央に現れる

| Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 小さい読み込み中の表示 | Android `I:116`・`I:213`・`I:340`。iOS は変更なし (`ios/Sources/KsCollectionView/KsImage.swift:92`・`ios/Sources/KsCollectionView/KsImageDeferredLoad.swift:36`) | Android `AI:1312` (取得・先読み待ち・高さ未定)。iOS `N:47` (取得だけ) | ✅ 一致 (iOS は弱い: 6) |
| 小さい失敗の表示 | 同上 | Android `AI:1312` (取得・先読み待ち・同梱)。iOS `N:47` (同梱だけ) | ✅ 一致 (iOS は弱い: 6) |
| 枠の大きさ | 同上。中身を枠まで広げない。同梱の画像そのものは左上のまま (`I:506` 付近・`I:532`) | Android `AI:1312` (小さい / 枠いっぱい × 決めた枠 / 与えない枠)・`KsImageShownFrameTest.kt:216` (画像そのものの位置)。期待値: 100 × 60dp、与えない枠は中身の 20 × 10dp。iOS `N:47` (枠の高さ 60) | ✅ 一致 (弱い: 7) |
| Requirement — Side Effects | 置き方の指定だけ | - | ✅ なし |

## 弱いテスト (❌ にしない)

1. 画面の外で高さの変わったヘッダーのある一覧で先頭へ送る (Android。前回の欠けは `AT:418` で埋まった): 残りは動きありの条件。動きなしは 80 → 420dp に高くなるが、動きありは続けて 420 → 300dp に低くなるため、「高くなった」後に動きを付けて送る組み合わせを表していない。前回の一時的な確認では、この組み合わせも正しく着いた
2. 上下で違う余白のある一覧で項目へ送る (Android。前回の欠けの大半は `AT:395` で埋まった): 残りは、余白のある不揃いな一覧への動きありの着地と、ヘッダー / フッターとの組み合わせ
3. 端で止まる位置 (Android): 上下の余白のある一覧、先頭の側、中身の短い一覧のテストが無い
4. 無効な命令・続けて出した命令: Android は、命令が動いている途中に次の命令・存在しない ID の命令を出すテストが無い (`AT:538` は 2 つを同時に出し、余白も無い)。iOS は、接続を解除した後のコントローラへ命令を出すテストが無い (`KsScrollController.detach` を通すのは破棄の経路だけ)
5. collection-layout の 3 Scenario (iOS): 右から左の言語、見出しの固定なし、狭いフッターと失敗・終端の表示が並ぶ構成、幅いっぱいのルートのヘッダーと見出しの横の位置を、一覧に載せて見るテストが無い。iOS の本体はこの change で変えていない
6. 小さい読み込み中・失敗の表示 (iOS): 先読みの完了を待つ経路、取得の失敗、枠の高さが決まらない構成のテストが無い。iOS の本体はこの change で変えていない
7. 枠の大きさ: 成功の状態の枠の大きさと、一覧の行の中での行の高さを、代わりの表示と比べるテストが無い (Android は一覧の外の縦の並びで確かめている)
8. 動いている間の更新 (iOS、今回の増分): 塊の組み直し (`C:1438`・`C:1445`) で見えている行を保つ処理を、動いている命令の途中で確かめるテストが無い。`T:129` の大きさの変化は列数の無い list で、`T:545` は命令と大きさの変化が同時。Scenario の THEN (着地) は、組み直しの後もフレームごとに求め直すため、この処理の有無によらない

このほか、次の許容差は広い。どちらも THEN は表せている。

- `T:357` (行き先が消える) の 150pt は「その場で止まる」に対して広い。先頭や末尾へ飛ばないことは表せている
- `T:272` は、更新の瞬間の飛び 100pt、逆向き 30pt までを許す (行の高さや間隔そのものの変化の分)。`evidence/runtime-check.md` の 2 の測定では最大 48pt、逆向き 0

余白が無く標準の動きに任せる命令の動きありの着地は、ホストアプリの無いテストで動かないため、`evidence/runtime-check.md` の 1 だけで確かめている。

## 一時的な確認

今回は行っていない。前回の Android の一時的な確認 4 件 (`verify-001.md`「一時的な確認」) は、Android の本体が前回から変わっていないため、そのまま有効。

## 追加検査

- tasks.md: 1.1〜4.2 のチェックは対応表・`ui/brief.md`・`evidence/runtime-check.md` と合い、虚偽なし。4.3 は、この検証の後に担当が流すため未完了で正しい
- 逆流検査: proposal.md・design.md・specs/・ui/mock/ は 2dc3ed4 以降に変更なし。tasks.md はチェックだけ
- 未記録乖離: なし。前回からの本体の変更は「動いている間の更新」と「動きの向き」の Scenario に対応する。余白の変更の途中の飛び (`review-005.md`「対象外の観察」) も、同じ処理で直している
- 付随修正: 3 件とも deviation.md に記録があり、テストがある (`T:585`・`T:615`・`T:508`)。Scenario に直接対応しないほかの変更 (画面に載っていない一覧への命令・ステータスバーのタップ・並べ替えの開始でやめる) は design.md の表にある (`T:698`・`T:644`)
- deviation.md の前回からの変更は、レビューの周回の行に 6 周目を足しただけ
- 旧挙動のテスト: 変更前の位置を表明するテストは残っていない
- UI: ui/brief.md に承認モックの記録と照合結果がある (前回から変更なし)。照合は自動で、オーナーは未確認。見出しの帯の約 4dp の差も書かれている
- 未判定: 体感ゲート (実機) はオーナーへの申し送り

## テストの結果

すべて HEAD (f9c1126) での、呼び出し元の結果を使った。この検証では流していない。

| 系統 | 結果 | 前回から |
|---|---|---|
| iOS 本体 全件 (iOS 27.0) | 642 件 / 失敗 0 | +1 (`T:272`) |
| iOS 本体 (iOS 17.5、`KsScrollCommandTests` と `KsNarrowContentPlacementTests`) | 34 件 / 失敗 0 | +1 (同上) |
| Android 本体 全件 | 547 件 / 失敗 0 | +2 (`AT:395`・`AT:418`) |

## spec への所見 (書き換えていない)

- 「画面の外で高さの変わったヘッダーのある一覧で先頭へ送る」は、proposal と design が iOS の変更として扱っているが、Scenario にはプラットフォームの限定が無い (前回と同じ)
