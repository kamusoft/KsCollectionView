# レビュー結果: ios-invalid-input-handling-gaps (1 回目)

**日付**: 2026-12-26
**判定**: APPROVED

## サマリー

合意スコープ (exploration.md の決定事項) の 4 点と、有限でない間隔の検査は、どれも決めたとおりに実装されている。layout 値の検査は、最初の表示と表示中の差し替えの両方で 1 か所の窓口を通り、置き換えた後の値だけがレイアウトと比較に渡る。core/ADR-0011・0006・0004 と Android の動きに合っている。指摘は、足したテストと既存のテストの重なり 1 件 (Minor) だけである。

## 照合した規約

- cross/comment-policy.md (always)
- cross/test-execution.md (テストの追加・実行・結果の報告)
- cross/runtime-behavior-verification.md (不具合修正の完了の判定)
- ios/performance-verification.md (レイアウトの経路に触れる。体感ゲートに当てないことは exploration.md の決定事項にある)

ロードしたスキル: なし (パッケージの指定どおり)
相手の拠り所: 節なし

## 実行したテスト

Debug 構成で、関わる 6 クラスだけを 1 回ずつ流した。全件は流していない。

| 環境 | 結果 |
|---|---|
| iPhone 17 / iOS 27.0 (Simulator) | 81 tests / 0 failures |
| iPhone 15 / iOS 17.5 (Simulator) | 81 tests / 0 failures |

内訳はどちらも KsGroupingEngineTests 33・KsPublicAPITests 30・KsSectionChunkingTests 8・KsLayoutMetricsTests 4・KsInvalidInputTests 3・KsTemplateRegistryTests 3。

## 確認した観点

**仕様充足**
- 列の数は 0 以下を 1 に、最小の幅は 0 以下と NaN を 1 に、間隔は負の値と有限でない値を 0 に置き換える。向き別の列の数は誤った側だけを 1 にする (`ios/Sources/KsCollectionView/KsGridColumns.swift:53`、`ios/Sources/KsCollectionView/KsCollectionLayout.swift:109`)
- 無限大の最小の幅は警告なしに 1 列、1 ポイントに満たない正の最小の幅は警告なしに 1 ポイントで計算する (`ios/Sources/KsCollectionView/KsLayoutMetrics.swift:18`)
- layout 値を読む箇所をすべて追い、置き換える前の値がレイアウト・塊の件数・先読みの幅・ドラッグの取りやめの判定に届かないことを確かめた。検査は `init` と `update` の先頭で済み、NaN が残って「毎回 layout が変わった」と判定されることもない
- 二重登録は `KsInvalidInput` を通り、重なったキーの名前を 1 度ずつ文面に入れ、後の登録で続ける。同じ文面は繰り返さない
- 並べ替えの説明コメントは、`kasane/concepts/core/core-model/collection-reorder.md` の iOS の境目での置き方の表と合っている。公開の説明に Android の動きを書いた箇所は残っていない
- 有効範囲と誤った値の扱いが、公開の説明コメントに書かれ、実装と合っている
- 実装のコミットは足場 (exploration.md) を書き換えていない。無断の逸脱も無い

**Android との一致**
- 置き換える値 (間隔 0・列の数 1・最小の幅 1) と、二重登録の後勝ちは Android と同じ。有限でない値の検査が iOS だけにあるのは、合意した範囲どおり

**テスト**
- 誤った値ごとに、置き換え先の正しい layout 値と同じ配置になることを、最初の表示と差し替えの両方で確かめている。警告に入る名前と入らない名前の両方を見ている
- 正しい値を不正入力と扱わないこと、境界 (0.5・1e-20・1・無限大) も押さえている
- この change で変わった振る舞いの旧い表明は残っていない。ただし、既存のテストとの重なりが 1 件ある (指摘事項)。待ち合わせは条件を見る形で、置き場も同じ対象の既存のファイルである
- ライブラリのテスト・Sample・利用者役の画面・利用者向け Skill・README に、0 以下の列の数や最小の幅、誤った間隔を使う箇所は無い (不正入力を確かめるテストを除く)

**設計品質**
- コメントは単独で意味が通り、公開の説明に内部の用語は無い。`scripts/comment-policy-lint.py` の禁止は 0 件で、触ったファイルに要確認の報告も無い
- 正しい値のときの追加の処理は、構成が届いたときの数回の比較だけである
- 新しい抽象や公開 API の追加は無く、スコープに対して過剰な作りは無い

**確かめていないこと**
- リリース構成での動きと、デバッグ構成で停止することは、自分では動かしていない。`evidence/invalid-layout-before-after.txt` の記録と、停止を外した Debug のテストの結果が食い違わないことまでを見た
- 並べ替えの説明コメントのとおりに iOS が動くことは、concepts の観測の記録と照らしただけである

## 指摘事項

### 🟡 Minor 負の間隔の最初の表示を確かめる既存のテストが、足したテストと重なっている

**該当箇所**: `ios/Tests/KsCollectionViewTests/KsGroupingEngineTests.swift:1003` (diff の外)、`ios/Tests/KsCollectionViewTests/KsInvalidInputTests.swift:82`

**問題点**: 既存の「Release では負の間隔を 0 として表示し警告する」は、行間・グループの間隔・見出しの下の間隔に負の値を渡した list を最初に表示し、0 での配置と警告の名前を見ている。足した「Release では誤った layout 値を最初の表示で置き換えて警告する」の -8 の list の行は、同じ操作で、間隔 0 の list と同じ配置になることと警告の名前を見ていて、同じ振る舞いを 2 か所で確かめる形になっている。テストは既存のものを使い回し、同じ振る舞いのテストを積み上げない決まりに外れる。動きの誤りではなく、残しても害は小さい。

**推奨修正**: 不正な layout 値の確認を足した側の表に集め、既存の 1 件を消す。警告が 1 件にまとまることの表明は `ios/Tests/KsCollectionViewTests/KsPublicAPITests.swift:295` にもある。

## アクションプラン

1. (任意) 上の重なりを、全件のテストを流す前に解く。直さずに進めてもよい
