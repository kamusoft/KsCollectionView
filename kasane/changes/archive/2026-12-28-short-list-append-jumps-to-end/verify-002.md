# 検証結果: short-list-append-jumps-to-end (002 回目)

**日付**: 2026-12-28
**判定**: INVALID

## 対応表

略記: `iOS 実装` = `ios/Sources/KsCollectionView/KsCollectionViewController.swift`、`Android 実装` = `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsPositionKeeper.kt`、`iOS テスト` = `ios/Tests/KsCollectionViewTests/KsEdgeInsertionTests.swift`、`Android テスト` = `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsCollectionViewGroupingTest.kt`

### Requirement: 全体が収まる一覧の末尾への挿入は、足した分が 1 画面に収まるときだけ末尾に留める

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (リスト、グリッドだけ、グループだけ、フッター) | iOS 実装 `:1395` `:1456` `:1466`、Android 実装 `:220` `:318` `:391` | iOS テスト `:200` `:220` の各条件、Android テスト `:905` `:936` | ✅ 一致 |
| 要件の本文 (グリッドとグループの組み合わせ) | Android 実装 `:406` が、画面の外の項目をグループの区切りを見ずに列数で割る。1.5 画面を超える追加を「収まる」と数える例がある (`review-002.md` の Major) | なし | ❌ 乖離 (未記録) |
| 要件の本文 (グリッドでは行の高さで数える) | iOS 実装 `:1475` が最後の項目 1 件の下端で測る。両 OS とも、画面の外の行に項目の高さの平均を掛ける (`review-002.md` の Minor) | なし | ❌ 乖離 (未記録) |
| 要件の本文 (取り直し・終端より前が先に当たる) | iOS 実装 `edgeToKeep`、Android 実装 `:195` `:216` (判定の順は変更なし) | 既存の `KsPagingPositionTests` (iOS)・`KsPagingPositionTest` (Android) | ✅ 一致 |
| 要件の本文 (末尾だけを表示していたときは変えない) | iOS 実装 `:1395`、Android 実装 `:220` の `onlyIfFits = atStart` | iOS テスト `:69` `:112`、Android テストの既存の末尾への挿入 | ✅ 一致 |
| 1 画面を超える分がまとめて届く | 同上 | iOS テスト `:200`、Android テスト `:905` | ✅ 一致 |
| 差し替えで前からあった項目の一部が無くなる | 同上 | iOS テスト「1 件を残す」、Android テスト「始めの項目が無くなる」 | ✅ 一致 |
| 並び順が同時に変わる | 同上。Android は、最初の項目が変わるときだけ先頭を要求する (`:222`) | 両方のテストの「並び順も変わる」 | ✅ 一致 |
| ページングの終端の後に 1 画面を超える分が届く | 同上 | 両方のテストの「終端の後」 | ✅ 一致 |
| 前からある項目より足した項目のほうがずっと高い | 測られた項目の平均で数える | 両方のテストの「前からある行より高い行」 | ✅ 一致 |
| 1 画面より高い項目を 1 件足す | 同上 | 両方のテストの「1 画面より高い 1 件」 | ✅ 一致 |
| 足した分が 1 画面に収まり、一覧が画面からあふれる | 同上 | iOS テスト `:220`、Android テスト `:936` (「高い見出し」を含む) | ✅ 一致 |
| 1 件ずつ増える一覧 | 同上 | iOS テスト `:243`、Android テスト `:965` | ✅ 一致 |
| 両端に同時に入る | 先頭の判定が先 (変更なし) | iOS テスト `:263`、Android テスト `:978` | ✅ 一致 |
| 先頭のままになる追加と一緒に、末尾へのスクロールを命令する | 命令の経路は変更なし | iOS テスト `:280`、Android テスト `:990` | ✅ 一致 |
| Side Effects (なし) | 変えるのは画面の表示位置と、画面の中だけの控え | - | ✅ 一致 |

### Requirement: フッターだけを付けた 0 件の一覧に項目が届いたら先頭から見せる

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 0 件から 1 画面を超える項目が届く | Android 実装 `:200`。iOS は前からこの動き | iOS テスト `:296`、Android テスト `:1003` | ✅ 一致 |
| Side Effects (なし) | 表示位置だけ | - | ✅ 一致 |

## ❌ の見立て

2 件とも実装を直す。spec は「リスト・グリッド、グループの有無によらない」「グリッドでは行の高さで数え」と書いていて、spec の不備ではない。例の足した分は 1.5〜2.3 画面で、約束しない範囲 (1 画面の前後) にも入らない。

## 追加検査

- tasks.md: 1.1〜3.1 のチェックに虚偽は無い。3.2 (4 系統の全件・iOS 17.5・lint) は未チェックのまま
- 逆流検査: `293a50c..7e2cb09` で proposal / specs / tasks は変わっていない
- 未記録乖離: 上の ❌ 2 件。`deviation.md` の 2 行は蒸留送りで、乖離の記録ではない
- 旧い期待の残り: 今回の修正の範囲には無い
- 付随修正: なし
- UI のモック: 対象外 (ui/ は無い)
- テスト: ここでは流していない。`7e2cb09` の全件の結果は、呼び出し元が確かめる。判定は全件の結果によらず、上の ❌ による
