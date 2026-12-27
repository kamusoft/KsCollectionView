# セカンドオピニオン: ios-group-header-height-not-remeasured (code-002)
**相方**: codex (ksn-reviewer) / **label**: so-code-ios-group-header-height-not-remeasured-002 / **日付**: 2026-12-27 / **対象**: ded65d8..90dc16e (修正は 8f9fdd6..90dc16e)
---
# レビュー結果: ios-group-header-height-not-remeasured (002 回目)

**日付**: 2026-12-27  
**判定**: CHANGES_REQUESTED  
**指摘件数**: Critical 0、Major 1、Minor 1、Suggestion 0  
**保存先**: `kasane/changes/ios-group-header-height-not-remeasured/review-002.md`

## サマリー

`90dc16e` では、縮んで新しく見えた見出しへの内容の引き渡し、再利用ビューの識別、取り出し方を変更したときの残存グループの先行更新が修正されている。ただし、先行更新が重複 ID を含む配列をそのまま使うため、Release では実際に表示する行と見出しの件数が食い違い、更新後も残る経路がある。取り出し方の差し替えを検証するテストには、差分の動きが始まる時点の枠の高さも確認してほしい。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md`（常時）
- `kasane/handbook/cross/test-execution.md`（本体テストの追加・結果の報告）
- `kasane/handbook/cross/runtime-behavior-verification.md`（見出しの再計測と差分適用の動作証跡）
- `kasane/handbook/ios/performance-verification.md`、`kasane/handbook/cross/scroll-performance-gate.md`（レイアウト経路の変更。体感判定は未判定）
- iOS の見出しの固定・塊・再構成の決定（ios/ADR-0006・0008・0009・0010）と、重複 ID、グループ、表示位置、ページングの決定（core/ADR-0011・0015・0017・0018・0020・0021・0033・0034）
- `kasane/concepts/ios/architecture/collection-engine.md`、`kasane/concepts/core/core-model/collection-items.md`、`kasane/concepts/core/styling/collection-layout.md`
- `kasane/lessons/code-review.md`（L-001・L-002）。静的レビューの指定に従い、計測値の再取得や動きの操作確認は行わず、既存の証跡とテストを確認した。

**ロードしたスキル**: `ksn-review`。追加のレビュースキルは空。  
**相手の拠り所**: 該当節なし。

## 確認した観点

- 修正差分 `8f9fdd6..90dc16e` を中心に、全体差分 `ded65d8..90dc16e` から差分適用・再計測・ページングへの接続を確認した。実装開始後の `proposal.md` とデルタスペックに変更は見当たらず、`deviation.md` は無い。
- 前回確定した再利用と 4 回の上限の問題には、セクション単位の記録と、先行更新中に新しく作る見出しへの次の内容の引き渡しが入った。取り出し方の変更時も値と出現順で照合する経路が入り、見出しの宣言・可視性の確認は配列比較より前になった。動きのテストでは観測行数とヒット先の検査が追加された。
- 枠の追従と中身の保持、固定と塊をまたぐ位置、末尾補正、次ページ判定、ドラッグ中の保留を、仕様・実装・テストで照合した。公開 API の差分は無い。
- ホスト報告では `KsGroupHeaderHeightTests`・`KsGroupingEngineTests`・`KsRootSupplementaryHeightTests` が iOS 27.0 と 17.5 で成功し、コメント・パス・識別情報の lint に違反は無かった。現リビジョンの実行件数、全件結果、`tasks.md:12` の追加時間 20 秒以内は未確認。`tasks.md:19` の全件確認は未チェック。
- `evidence/` の静止画 3 点を確認した。見出しの開閉、入力欄、塊を移動した後の表示を確認でき、個人を識別する内容の写り込みは見当たらなかった。

## 指摘事項

### [🟠 Major] Release で重複 ID を除いた後も、見出しに除外済みの項目が残る

**該当箇所**: `ios/Sources/KsCollectionView/KsCollectionViewController.swift:1086`、`ios/Sources/KsCollectionView/KsCollectionViewController.swift:1107`、`ios/Sources/KsCollectionView/KsCollectionViewController.swift:1320`

**問題点**: 先行更新は `next.items` をそのままグループ化し、見出しのクロージャに渡す。後続の `apply` は `KsSnapshotPlanner` に従い、Release では安定 ID の重複を後勝ちで畳む。たとえば、表示中のグループ A が `[行1]` のとき、同じ ID・同じグループ値を持つ別の項目を先頭に足して `[重複項目, 行1]` を渡すと、見出しは 2 件で構成される一方、実際の行は後勝ちで元の 1 件になる。ほかの構成も同じなら snapshot の変更が無く、取り出し方も変わっていないため、`apply` は見出しを設定し直さずに戻る。件数や件数に応じた高さが次の更新まで残り、core/ADR-0011 の後勝ちの表示と整合しない。静的な経路追跡による指摘。

**推奨修正**: 先行更新のグループ判定と見出しに渡す項目を、snapshot と同じ後勝ち処理を通した配列から求める。重複項目を除くと snapshot に差分が出ないケースで、行数・見出しの件数・枠の高さが一致することを Release で確認する。

### [🟡 Minor] 取り出し方の差し替えテストが、動きの始めの枠の高さを観測していない

**該当箇所**: `ios/Tests/KsCollectionViewTests/KsGroupHeaderHeightTests.swift:411`、`ios/Tests/KsCollectionViewTests/KsGroupHeaderHeightTests.swift:417`

**問題点**: 削除と取り出し方の差し替えの両ケースで、動きの始めに確認するのはラベルだけ。残る見出しのラベルが新しくなっても、枠が旧高の 40pt のままで、差分の完了後に 100pt へ追従する実装ならテストを通る。今回の先行更新で防ぐべき、動きが終わってから行がもう一度動く回帰を検出できない。

**推奨修正**: ラベルを読むのと同じ時点で、残る見出しの枠が 100pt になっていることを、更新前に捕捉したビューで確認する。

## アクションプラン

1. 先行更新と snapshot で使う項目を揃え、Release の後勝ちで snapshot に差分が出ないケースを確認する。
2. 差分の動きの始めに、残る見出しの枠の高さを検証する。
3. ホスト側の全件実行が終わったら、OS・対象ごとの実行件数と失敗件数、および追加テストの所要時間を記録する。

## 突き合わせ結果

ホスト側 (review-002) は APPROVED で、指摘は無かった。

| 指摘 | 出典 | 採否 | 対応 |
|---|---|---|---|
| Release で重複 ID を畳む前の項目で見出しを作る (Major) | 相方 | 採用 | Release の一時のビルドで再現した (3 件のグループの見出しが 4 件の高さ 24pt になる)。差分の適用と同じ後勝ちの処理を通してから区切る。Release だけで動くテストを足し、直す前に落ちて直した後に通ることを確かめた |
| 取り出し方の差し替えのテストが、動きの始めの枠の高さを見ていない (Minor) | 相方 | 採用 | ラベルと同じ時点で、残る見出しの枠が 100pt であることを確かめる |
