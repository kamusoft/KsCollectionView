# レビュー結果: ios-invalid-input-handling-gaps (2 回目)

**日付**: 2026-12-26
**判定**: APPROVED

## サマリー

review-001.md の Minor (負の間隔のテストの重なり) は、既存の 1 件を消すことで解消した。消したテストが確かめていた振る舞いは、足したテストの表と公開 API のテストに残っている。修正の範囲 (`edf2823..0c62a3c`) は、そのテストの削除と review-001.md の追加だけで、本体のソースと足場は変わっていない。

## 照合した規約

- cross/comment-policy.md (always)
- cross/test-execution.md (テストの変更)

ロードしたスキル: なし (パッケージの指定どおり)
相手の拠り所: 節なし

## 確認した観点

全件のテストを担当が同じ場所で流しているため、ビルドとテストは実行せず、読むだけで判定した。テストの成否はこの判定に含まない。

**消したテストの振る舞いが残っているか**

| 消した表明 | 残っている場所 |
|---|---|
| 負の行間・グループの間隔・見出しの下の間隔を、最初の表示で 0 として配置する | `ios/Tests/KsCollectionViewTests/KsInvalidInputTests.swift:82`。表の -8 の list の行が、見出しつきの 2 グループの全項目の位置を、間隔 0 の list と比べる。3 つの間隔のどれが残っても項目の位置がずれるので、見つかる |
| 警告に 3 つの間隔の名前が入り、`columnSpacing` は入らない | 同じテストの `assertWarned` が、入る名前と入らない名前の両方を見る |
| 誤った間隔が複数あっても、警告は 1 件にまとまる | `ios/Tests/KsCollectionViewTests/KsPublicAPITests.swift:295` が文面の件数を見る |

**使われなくなった部品**
- 消したテストが使っていた部品 (`showInsideSafeArea`・`settleLayout`・`groupHeaderFrames`・`itemFrames`・`makeRows`・`makeController`・`waitForItems`) は、どれも同じファイルのほかのテストが使っている
- 「不正入力」の区切りのコメントと `KsInvalidInput` の後始末は、離れた同じグループの値のテストが引き続き使う

**そのほか**
- 作業の範囲の外の変更と、足場 (exploration.md) の書き換えは無い
- 1 回目の判定の根拠にした本体のソースは変わっていないので、そのまま成り立つ

## 指摘事項

なし

## アクションプラン

修正は不要。全件のテストの件数を報告するとき、`KsGroupingEngineTests` は 1 回目の 33 件から 1 件減って 32 件になる。
