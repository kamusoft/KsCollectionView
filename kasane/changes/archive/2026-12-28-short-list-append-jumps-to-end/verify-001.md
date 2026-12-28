# 検証結果: short-list-append-jumps-to-end (001 回目)

**日付**: 2026-12-28
**判定**: VALID

## 対応表

略記: `iOS 実装` = `ios/Sources/KsCollectionView/KsCollectionViewController.swift`、`Android 実装` = `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsPositionKeeper.kt`、`iOS テスト` = `ios/Tests/KsCollectionViewTests/KsEdgeInsertionTests.swift`、`Android テスト` = `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsCollectionViewGroupingTest.kt`

### Requirement: 全体が収まる一覧の末尾への挿入は、足した分が 1 画面に収まるときだけ末尾に留める

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (リスト・グリッド・グループ・フッター) | iOS 実装 `:1395` `:1456` `:1465`、Android 実装 `:233` `:317` `:387` | iOS テスト `:344` `:361` の各条件、Android テスト `:905` `:932` | ✅ 一致 |
| 要件の本文 (取り直し・終端より前が先に当たる) | iOS 実装 `edgeToKeep`、Android 実装 `keepEdge` (どちらも判定の順は変更なし) | 既存の `KsPagingPositionTests` (iOS)・`KsPagingPositionTest` (Android) | ✅ 一致 |
| 要件の本文 (末尾だけを表示していたときは変えない) | iOS 実装 `:1395` (先頭も表示していたときだけ測る)、Android 実装の `onlyIfFits = atStart` | iOS テストの既存の末尾への挿入 2 件、Android テスト `:797` `:803` `:854` | ✅ 一致 |
| 1 画面を超える分がまとめて届く | 同上 | iOS テスト `:200` (表示位置の動きが付かないことも見る)、Android テスト `:905` (40 フレームを見る) | ✅ 一致 |
| 差し替えで前からあった項目の一部が無くなる | 同上 | iOS テスト「1 件を残す」、Android テスト「始めの項目が無くなる」 | ✅ 一致 |
| 並び順が同時に変わる | 同上。Android は先頭の要求を足した | 両方のテストの「並び順も変わる」 | ✅ 一致 |
| ページングの終端の後に 1 画面を超える分が届く | 同上 | 両方のテストの「終端の後」 | ✅ 一致 |
| 前からある項目より足した項目のほうがずっと高い | 測られた行の平均で数える | 両方のテストの「前からある行より高い行」 | ✅ 一致 |
| 1 画面より高い項目を 1 件足す | 同上 | 両方のテストの「1 画面より高い 1 件」 | ✅ 一致 |
| 足した分が 1 画面に収まり、一覧が画面からあふれる | 同上 | iOS テスト `:220`、Android テスト `:932` (足した最初の項目が見えることも見る) | ✅ 一致 |
| 1 件ずつ増える一覧 | 同上 | iOS テスト `:243`、Android テスト `:957` | ✅ 一致 |
| 両端に同時に入る | 先頭の判定が先 (変更なし) | iOS テスト `:263`、Android テスト `:970` | ✅ 一致 |
| 先頭のままになる追加と一緒に、末尾へのスクロールを命令する | 命令の経路は変更なし | iOS テスト `:280`、Android テスト `:982` | ✅ 一致 |
| Side Effects (なし) | 変えるのは画面の表示位置と、画面の中だけの控え | - | ✅ 一致 |

### Requirement: フッターだけを付けた 0 件の一覧に項目が届いたら先頭から見せる

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 0 件から 1 画面を超える項目が届く | Android 実装 `:198`。iOS は前からこの動き | iOS テスト `:296`、Android テスト `:995` | ✅ 一致 |
| Side Effects (なし) | 表示位置だけ | - | ✅ 一致 |

## 追加検査

- tasks.md: 1.1〜3.1 のチェックは、実装・テスト・`evidence/` と合っている。3.2 (4 系統の全件・iOS 17.5・lint) は未チェックのまま。このうち iOS 27.0 と Android 本体の全件をここで流した。Sample の 2 系統と iOS 17.5 は実装側が流したと報告を受けたもので、ここでは流していない。iOS 17.5 は、全件で落ちた 1 件を直した後、そのクラスだけを流し直している
- 逆流検査: proposal / specs / tasks は、実装と同じコミットで変わっている。提案への相方レビュー (`second-opinion-spec-001.md`) の採用分と中身が対応する。同じコミットなので、実装より先に直したかどうかは履歴からは確かめられず、呼び出し元の説明による
- 未記録乖離: なし (deviation.md は無い)
- 旧い期待の残り: なし。`ios/Tests/KsCollectionViewTests/KsRootSupplementaryHeightTests.swift` の期待は新しい振る舞いに直っている
- 付随修正: なし
- UI のモック: 対象外 (ui/ は無い)
- テスト: iOS 本体 666 件 / 0 失敗、Android 本体 558 件 / 0 失敗 / 0 スキップ

❌ は 0 件。
