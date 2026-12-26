# 一致検証: no-item-placeholder-overlaps-tall-header (003 回目)

**日付**: 2026-12-26
**判定**: VALID (条件つき)

乖離・欠落は 0 件。

**条件**: 修正後のテスト 4 系統の全件 (tasks.md の 3.4) が、件数つきで失敗 0 になること。この検証ではテストを実行していない。1 件でも失敗すれば INVALID に変わる。

## 対応表

パスの略記:

- `ios/` = `ios/Sources/KsCollectionView/`、`android/` = `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/`
- iT = `ios/Tests/KsCollectionViewTests/KsEmptyDisplayTests.swift`、aT = `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsEmptyDisplayTest.kt`

行番号は今のコミットのもの。

### Requirement: 0 件の表示は中身の一部として並ぶ

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 | `ios/KsEmptyDisplayPlacement.swift:32`、`ios/KsCompositionalLayout.swift:40`・`:47`、`ios/KsCollectionViewController.swift:2221`、`android/KsEmptyDisplay.kt:67`・`:79`・`:157`・`:188`、`android/KsCollectionView.kt:692`・`:904` | iT:21、aT:63 (表の計算) | ⚠️ deviation 記録済み (`deviation.md:4` 大きさを後から決める表示、`:5` 余白の合計が一覧を超えるとき)。ほかは一致 |
| ヘッダーもフッターも無い一覧 | 同上 | iT:59・iT:154、aT:184・aT:213 | ✅ 一致 (余白の合計が一覧を超える場合だけ `deviation.md:5`) |
| 低いヘッダーとフッターのある一覧 | 同上 | iT:59、aT:118 | ✅ 一致 |
| 片方だけがある一覧 | 同上 | iT:59 (安全領域)・iT:21 (余白)、aT:184・aT:213 | ✅ 一致 |
| 見えている範囲より高いヘッダー | 同上 | iT:59・iT:138、aT:118 | ✅ 一致 |
| 見えている範囲に収まらない高さの表示 | 同上 | iT:154、aT:213 | ✅ 一致 |
| 出す表示が無い状態 | `ios/KsCollectionViewController.swift:2177`、`android/KsPaging.kt` の `hasEmptyDisplay` | iT:100、aT:166 (期待値: フッターの上端 = ヘッダーの高さ 100) | ✅ 一致 |
| 0 件の表示は中身の一部として並ぶ — Side Effects | 表示の状態だけを変える | - | ✅ 一致 (なし) |

### Requirement: 0 件の表示は切り替わりと大きさの変化に追従する

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (位置の保ち方、ヘッダーの中身の状態) | `ios/KsCollectionViewController.swift:2280`・`:921`・`:386`、`android/KsPositionKeeper.kt:91`・`:164`・`:180` | iT:180・iT:268・iT:311・iT:376、aT:448・aT:430・aT:491 | ✅ 一致。高さの違う表示への入れ替わりは aT:471 (期待値: フッターの上端 = ヘッダー 100 + 新しい表示の高さ - スクロールした長さ) |
| 0 件から項目が届く | 同上 | iT:322、aT:401 | ✅ 一致 |
| 先頭を表示中に 0 件から項目が届く | 同上 | iT:322・iT:388、aT:401・aT:380 | ✅ 一致 |
| 項目が無くなる | 同上 | iT:344、aT:506 | ✅ 一致 |
| ヘッダーの途中を見ている間に項目が無くなる | 同上 | iT:344 (位置 150)、aT:530 | ✅ 一致 |
| 状態だけが変わる | `ios/KsCompositionalLayout.swift:40`、`android/KsCollectionView.kt:939` | iT:59 (置き場)・iT:287 (途中の位置)、aT:357 | ✅ 一致 |
| ヘッダーの高さが変わる | `ios/KsCollectionViewController.swift:2221`、`android/KsEmptyDisplay.kt:157` | iT:180、aT:299 | ✅ 一致 |
| フッターの高さが変わる | 同上 | iT:230、aT:299 | ✅ 一致 |
| 一覧の大きさと余白が変わる | 同上、`ios/KsCollectionViewController.swift:472` | iT:247、aT:299・aT:184 | ✅ 一致 |
| 0 件の表示が自分で高さを変える | `ios/KsPagingPlaceholderView.swift:52`、`android/KsEmptyDisplay.kt:157` | iT:211、aT:299 | ✅ 一致 |
| 0 件の表示は切り替わりと大きさの変化に追従する — Side Effects | 表示の状態とスクロールの位置だけを変える | - | ✅ 一致 (なし) |

### Requirement: 0 件の表示とヘッダー / フッターの操作は互いを妨げない

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (表示の中の操作を行える) | `ios/KsPagingPlaceholderView.swift:12`、`ios/KsCollectionViewController.swift:2210` | iT:120 | ✅ 一致 |
| 高いヘッダーと再試行 | 同上、`android/KsCollectionView.kt:904` | iT:413、aT:551 (期待値: それぞれ 1 回) | ✅ 一致 |
| 引っ張っている間 | 既存の引っ張りの処理 | iT:445、aT:564 | ✅ 一致 |
| 0 件の表示とヘッダー / フッターの操作は互いを妨げない — Side Effects | 再試行と取り直しの呼び方は変えていない | iT:413・aT:551 と、既存の再試行・引っ張りのテスト | ✅ 一致 (なし) |

## 前回の不足と、読みが分かれた点

| 前回 | 状況 |
|---|---|
| 「状態だけが変わる」の iOS の確認が空振りする見込み | 解消。フッターが見える条件に替わり、取れなければ失敗する (iT:287) |
| Android で、高さの違う表示へ入れ替わると内容の座標での位置が動く見込み | 解消。内容の座標で保つ読み方に決まり、iOS とそろった (`android/KsPositionKeeper.kt:91`、aT:471) |

片方のプラットフォームだけにテストが足りない Scenario は、残っていない。

## 追加検査

- テストの無い Scenario: 0 件
- tasks.md: 未完了は 3.4 (テスト 4 系統の全件と lint) だけで、チェックも付いていない。虚偽のチェックは見つからなかった
- 逆流: なし。`a500df3..HEAD` で proposal.md・specs/・承認モックは変わっていない
- 未記録の乖離: なし
- deviation: 3 件 (高さの補間の付随修正、大きさを後から決める表示の切り詰め、余白の合計が一覧を超えるときのスクロール)。付随修正を確かめるテストは aT:340
- 旧い表明の残り: なし。修正の範囲で変わった振る舞い (0 件のままの状態の変化での位置) を旧いまま表明するテストは見つからなかった
- UI: 承認モックの記録と照合結果がある。修正の範囲は 4 つの状態の配置を変えない
- テストの全件: **この検証では未確認**。受けた報告は次のとおりで、自分では確かめていない
  - 前回のコミット (67477e8): iOS 607・iOS Sample 48・Android 537・Android Sample 164、失敗 0・スキップ 0
  - 修正後: iOS の `KsEmptyDisplayTests` 20 件が iOS 27.0 と 17.5 で成功、Android 本体 537 件が成功。iOS の全件と Sample の 2 系統は結果待ち
- lint: コメント規約・ローカルの絶対パス・識別子の 3 種を流し、違反は 0 件
