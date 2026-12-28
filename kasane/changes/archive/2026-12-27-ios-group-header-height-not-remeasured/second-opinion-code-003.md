# セカンドオピニオン: ios-group-header-height-not-remeasured (code-003)
**相方**: codex (ksn-reviewer) / **label**: so-code-ios-group-header-height-not-remeasured-003 / **日付**: 2026-12-27 / **対象**: ded65d8..af4164f (修正は 90dc16e..af4164f)
---
# レビュー結果: ios-group-header-height-not-remeasured (003 回目)

**日付**: 2026-12-27  
**対象**: `af4164f`  
**判定**: APPROVED  
**指摘件数**: Critical 0、Major 0、Minor 1、Suggestion 0  
**保存先**: `kasane/changes/ios-group-header-height-not-remeasured/review-003.md`

## サマリー

前回の確定指摘 2 件は解消されている。先行更新と snapshot が同じ後勝ち処理を使うようになり、重複 ID を除くと snapshot に差分が出ない場合も、見出しは実際に表示する行の件数で作られる。グループの削除と取り出し方の差し替えの両方で、差分の動きが始まる時点の見出しの高さも検証される。Release 専用の回帰テストには、標準ターゲットから再実行できない既存の制約が残る。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md`（常時）
- `kasane/handbook/cross/test-execution.md`（回帰テストの追加、Release 構成、実行結果の報告）
- `kasane/handbook/cross/runtime-behavior-verification.md`（見出しの再計測と差分適用の証跡）
- `kasane/handbook/ios/performance-verification.md`、`kasane/handbook/cross/scroll-performance-gate.md`（レイアウト経路と更新時の処理費用）
- core/ADR-0011・0015 と ios/ADR-0006・0008・0009・0010、および `collection-items`・`collection-layout`・`collection-engine` の関連節（重複 ID、グループの識別、見出しの更新）
- `kasane/lessons/code-review.md`（計測値の再現と動きの過程）。静的レビューの指定に従い、ホスト側の結果と記録済みの証跡を参照した。

**ロードしたスキル**: `ksn-review`。追加のレビュースキルは空。  
**相手の拠り所**: 該当節なし。

## 確認した観点

- `90dc16e..af4164f` を中心に、`ded65d8..af4164f` の関連箇所から、先行更新、グループの照合、snapshot の差分なしで戻る経路を追跡した。実装開始後の提案・デルタスペックに変更はなく、`deviation.md` は無い。
- 先行更新は後勝ち処理を通した配列から、グループの値・出現順と、見出しに渡す項目を求める。Debug の assertion と Release の警告ログの経路も確認した。公開 API の差分は無い。
- グループの削除と取り出し方の差し替えでは、更新前に捕捉した残存ビューについて、ラベルと同じ時点で枠が 100pt であることを検証している。
- ホスト報告では、`90dc16e` で本体は iOS 27.0・17.5 とも各 660 件、iOS Sample は 48 件成功。`af4164f` では関連クラスが両 OS で成功し、既存テスト 2 ファイルを除いた写しで iOS 27.0 の Release 18 件が成功した。コメント・パス・識別情報の lint に違反は無い。現版の全件結果は再実行中で、追加テストの所要時間 20 秒以内も未確認。スクロール性能の体感は未判定。

## 指摘事項

### [🟡 Minor] Release 専用の回帰テストを標準ターゲットから実行できない

**該当箇所**: `ios/Tests/KsCollectionViewTests/KsGroupHeaderHeightTests.swift:425`、`ios/Tests/KsCollectionViewTests/KsDefaultSeparatorColorTests.swift:116`、`ios/Tests/KsCollectionViewTests/KsReorderEngineTests.swift:1047`、`evidence/runtime-check.md:110`

**問題点**: 重複 ID の回帰テストは Release でのみ有効になる。標準のテストターゲットでは、既存の 2 ファイルが Debug 専用の宣言を参照するため、Release ではテストバンドルのコンパイルで止まる。写しでの修正前後の比較は今回の修正を裏付けているが、同じ回帰を後から検出するには、毎回写しを作って対象ファイルを外す必要がある。

**推奨修正**: 既存テストの Debug 専用の計測に依存する箇所を整理し、標準ターゲットの Release 構成で重複 ID の回帰テストを実行できるようにする。既存のコンパイル制約への対応として別件で扱える。

## アクションプラン

1. ホスト側の全件実行が終わったら、対象・OS ごとの実行件数と失敗件数、および追加テストの所要時間を記録する。
2. 標準ターゲットでの Release 回帰テストの実行を、既存のテスト構成の課題として追跡する。

## 突き合わせ結果

ホスト側 (review-003) も APPROVED で、指摘は無かった。

| 指摘 | 出典 | 採否 | 対応 |
|---|---|---|---|
| Release 専用のテストを標準のターゲットから流せない (Minor) | 相方 (ホスト側も所見として記載) | 降格 (範囲外) | 原因は、起点より前からある 2 つのテストファイルが Debug だけの宣言を使っていること。この変更では触らず、完了報告の「スコープ外の発見」に載せる |
