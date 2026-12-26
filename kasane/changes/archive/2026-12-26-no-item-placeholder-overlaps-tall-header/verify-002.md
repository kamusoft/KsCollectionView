# 一致検証: no-item-placeholder-overlaps-tall-header (002 回目)

**日付**: 2026-12-26
**判定**: VALID (条件つき)

乖離・欠落は 0 件。前回の 2 件は解消した。

**条件**: テスト 4 系統の全件 (tasks.md の 3.4) が、件数つきで失敗 0 になること。この検証ではテストを実行していない。1 件でも失敗すれば INVALID に変わる。

## 対応表

パスの略記:

- `ios/` = `ios/Sources/KsCollectionView/`、`android/` = `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/`
- iT = `ios/Tests/KsCollectionViewTests/KsEmptyDisplayTests.swift`、aT = `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsEmptyDisplayTest.kt`

状態の付け方は前回と同じ。どちらのプラットフォームのテストも Scenario を表現していなければ「欠落」とし、片方にだけ足りない部分があるものは「一致」として、下の「片側だけの不足」に書く。

### Requirement: 0 件の表示は中身の一部として並ぶ

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 | `ios/KsEmptyDisplayPlacement.swift:32`、`ios/KsCompositionalLayout.swift:40`・`:47`、`ios/KsCollectionViewController.swift:2221`、`android/KsEmptyDisplay.kt:67`・`:79`・`:157`・`:188`、`android/KsCollectionView.kt:692`・`:904` | iT:21、aT:63 (表の計算) | 一致。「スクロールで全体を見られる」の Android の例外は deviation 記録済み |
| ヘッダーもフッターも無い一覧 | 同上 | iT:59・iT:154、aT:184・aT:213 | 一致 |
| 低いヘッダーとフッターのある一覧 | 同上 | iT:59、aT:118 | 一致 |
| 片方だけがある一覧 | 同上 | iT:59 (安全領域)・iT:21 (余白)、aT:184・aT:213 | 一致 |
| 見えている範囲より高いヘッダー | 同上 | iT:59・iT:138、aT:118 | 一致 |
| 見えている範囲に収まらない高さの表示 | 同上 | iT:154、aT:213 | 一致 |
| 出す表示が無い状態 | `ios/KsCollectionViewController.swift:2177`、`android/KsPaging.kt:99` | iT:100、aT:166 (差し替えない一覧の待機・失敗・終端。期待値: フッターの上端 = ヘッダーの高さ 100) | 一致 (前回の欠落を解消) |
| 0 件の表示は中身の一部として並ぶ — Side Effects | 表示の状態だけを変える | - | 一致 (なし) |

### Requirement: 0 件の表示は切り替わりと大きさの変化に追従する

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (位置の保ち方、ヘッダーの中身の状態) | `ios/KsCollectionViewController.swift:2280`・`:921`・`:386`、`android/KsPositionKeeper.kt:89`・`:162`・`:178` | iT:180・iT:268・iT:292・iT:353、aT:442・aT:424・aT:476 | 一致 |
| 0 件から項目が届く | 同上 | iT:303、aT:395 | 一致 |
| 先頭を表示中に 0 件から項目が届く | 同上 | iT:303・iT:365、aT:395・aT:374 | 一致 |
| 項目が無くなる | 同上 | iT:325、aT:491 | 一致 |
| ヘッダーの途中を見ている間に項目が無くなる | 同上 | iT:325 (位置 150)、aT:515 | 一致 |
| 状態だけが変わる | `ios/KsCompositionalLayout.swift:40`、`android/KsCollectionView.kt:939` | iT:59・iT:268、aT:351 | 一致 (iOS は下の不足あり) |
| ヘッダーの高さが変わる | `ios/KsCollectionViewController.swift:2221`、`android/KsEmptyDisplay.kt:157` | iT:180、aT:293 (更新で変える・内側の状態で変えるの両方) | 一致 |
| フッターの高さが変わる | 同上 | iT:230、aT:293 | 一致 |
| 一覧の大きさと余白が変わる | 同上、`ios/KsCollectionViewController.swift:472` | iT:247、aT:293・aT:184 | 一致 |
| 0 件の表示が自分で高さを変える | `ios/KsPagingPlaceholderView.swift:52`、`android/KsEmptyDisplay.kt:157` | iT:211、aT:293 | 一致 |
| 0 件の表示は切り替わりと大きさの変化に追従する — Side Effects | 表示の状態とスクロールの位置だけを変える | - | 一致 (なし) |

### Requirement: 0 件の表示とヘッダー / フッターの操作は互いを妨げない

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (表示の中の操作を行える) | `ios/KsPagingPlaceholderView.swift:12`、`ios/KsCollectionViewController.swift:2210` | iT:120 (余白の枠と重なる場合) | 一致 (前回の乖離を解消) |
| 高いヘッダーと再試行 | 同上、`android/KsCollectionView.kt:904` | iT:390、aT:536 (期待値: それぞれ 1 回) | 一致 |
| 引っ張っている間 | 既存の引っ張りの処理 | iT:422、aT:549 | 一致 |
| 0 件の表示とヘッダー / フッターの操作は互いを妨げない — Side Effects | 再試行と取り直しの呼び方は変えていない | iT:390・aT:536 と、既存の再試行・引っ張りのテスト | 一致 (なし) |

## 前回の乖離・欠落

| 前回 | 状況 |
|---|---|
| 要件「操作は互いを妨げない」(iOS) の乖離 | 解消。奥行きを明示し、上と下の余白の枠が重なる場合の当たり判定を iT:120 が確かめる |
| Scenario「出す表示が無い状態」のテストの欠落 | 解消。iT:100 と aT:166 |

## 片側だけの不足

| Scenario | 不足 |
|---|---|
| 状態だけが変わる | iOS の「途中の位置を経ずに」。iT:278 に確認が足されたが、フッターが画面の外にある条件なので nil になり、必ず成功する見込み (`review-002.md` の Minor)。Android は aT:351 が 1 フレームずつ確かめている |

前回あった「ヘッダーの内側の状態だけで変える」(Android) の不足は解消した。

## 読みが分かれる点

- 前回の「0 件のまま取り直しが終わる更新」(iOS) は、先頭を表示する側に決まり、実装とテスト (iT:292) がそろった。core/ADR-0021 の扱いと合う。Android は位置を保つが、この差は `kasane/concepts/core/core-model/collection-paging.md` の「両プラットフォームの差」に受け入れ済みとして書かれている
- Android で、フッターが先頭に見えている間に高さの違う表示へ入れ替わると、画面の上のフッターの場所が保たれ、内容の座標での位置は高さの差だけ動く見込み (未確認)。デルタスペックの「スクロールした位置を保つ」をどちらで読むかが決まっていないため、乖離には数えていない (`review-002.md` の「未確認の疑い」1)

## 追加検査

- テストの無い Scenario: 0 件
- tasks.md: 未完了は 3.4 (テスト 4 系統の全件と lint) だけで、チェックも付いていない。虚偽のチェックは見つからなかった
- 逆流: なし。`a500df3..HEAD` で proposal.md・specs/・承認モックは変わっていない (ui/brief.md は照合結果の追記だけ)
- 未記録の乖離: なし
- deviation: 2 件 (高さの補間の付随修正、大きさを後から決める Composable の切り詰め)。付随修正を確かめるテストは aT:334
- 旧い表明の残り: なし。`ios/Tests/KsCollectionViewTests/KsPagingDisplayTests.swift:256` も、中身と一緒に動く振る舞いに直っている
- UI: 承認モックの記録と照合結果がある
- テストの全件: **この検証では未確認**。直す前のコミットで 4 系統の全件、直した後に iOS の 3 クラス 53 件と Android 本体の 537 件が成功したという報告を受けているが、自分では確かめていない。直した後の iOS の全件・iOS Sample・Android Sample の結果は報告にも無い
- lint: コメント規約・ローカルの絶対パス・識別子の 3 種を流し、違反は 0 件
