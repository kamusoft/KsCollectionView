# レビュー結果: android-unspecified-min-item-width-crash (001 回目)

**日付**: 2026-12-27
**判定**: APPROVED

## サマリー

合意したスコープ (exploration.md の決定事項) のとおりに実装されている。`minItemWidth` の `Dp.Unspecified` と有限でない間隔は、デバッグビルドで停止し、リリースビルドで警告を出して 1dp / 0 として表示を続ける。検査と実効値は同じ判定関数を使い、表示 (`resolveGridCells`) と先読み (`resolveColumnCount`) は同じ実効値を読む。指摘は無い。

## 照合した規約

- ソースコメント規約 (always) — ソースのコメントを書き換えている。公開の説明コメントに内部用語が無いこと、足したコメントが単独で読めることを本文から判定した。`scripts/comment-policy-lint.py` は禁止 0 件
- テスト実行規約 — テストの実行・報告・追加
- 実行時挙動の検証規約 — 不具合修正の完了判定。症状 (例外・配置の崩れ) をユニットテストで再現できるため、適用範囲の「対象外」に当たり、修正前に落ちるテストが再現手順を兼ねる
- Android 性能検証の手順 — 当てはまらないと判断した。項目の描画・再利用・高さ補間・スクロールの経路は変わらない

ロードしたスキル: ksn-review のみ (`skills.code-review` などは空)
相手の拠り所: 節なし
関連する決定・概念: core/ADR-0011、`kasane/concepts/core/styling/collection-layout.md`、`kasane/concepts/android/architecture/compose-wrapper.md`
教訓: `kasane/lessons/code-review.md` の L-001 (計測値の証跡) と L-002 (動きの過程) は、どちらもこの変更に該当しない

## 流したテスト

| 対象 | 件数 | 失敗 | スキップ |
|---|---|---|---|
| Android 本体 (`:kscollectionview:testDebugUnitTest --rerun-tasks`) | 549 (34 クラス) | 0 | 0 |
| Android Sample (`:app:testDebugUnitTest --rerun-tasks`) | 164 (21 クラス) | 0 | 0 |

リポジトリの外に置いた `android/` のコピーで、次の 2 つも確かめた (どちらも 1 回)。

**修正前の本体 (eaae044 の main の 4 ファイル) に、この変更のテストを当てた結果**: 足した・直したテスト 4 件がすべて落ちた。

| テスト | 修正前の失敗 |
|---|---|
| `unspecifiedMinItemWidthIsOneDpInRelease` | `IllegalArgumentException: Provided min size should be larger than zero.` |
| `invalidLayoutValuesAreDetected` | `Dp.Unspecified` の行間が検出されない |
| `invalidSpacingsAreZeroInRelease` | 警告が出ない |
| `invalidValuesResolveLikeTheirReplacements` | `ArithmeticException: / by zero` |

**この変更のテストが直接は触れていない組み合わせを、一時的なテストで確かめた結果**:

| 渡した値 | 結果 |
|---|---|
| `minItemWidth` が `Dp.Unspecified`、行間が `Dp.Unspecified`、列間が無限大 (デバッグビルドの扱い) | それぞれ `IllegalStateException` で停止し、文は警告と同じ |
| `minItemWidth` が無限大 (列間 0 と 8dp、リリースビルドの扱い) | 1 列、警告なし。修正前と同じ |
| `minItemWidth` が 0.5dp | 1dp の列、警告なし |
| `minItemWidth` が `Dp.Unspecified` で、行間・列間も有限でない | 1dp の列・間隔 0。警告は間隔 1 件と最小の幅 1 件 |
| `minItemWidth` が負の無限大、または 0 | 1dp の列、警告あり |

## 確認した観点

**仕様充足**
- 決定事項の各行を実装と突き合わせた。`contentPadding` と列数の扱い・文には触れておらず、スコープの外に出ていない
- 警告の文を iOS (`KsCollectionLayout.swift`・`KsGridColumns.swift`) と突き合わせた。間隔は同じ文で、誤った項目の名前を 1 件にまとめている。最小の幅は「1dp」の単位だけが違い、決定事項のとおり
- 公開の説明コメントは、間隔と `KsColumns.Adaptive` の両方で iOS と同じ内容になっている
- 実装のコミットは足場を書き換えていない。deviation.md は無く、記録の無い逸脱も見つからなかった
- 長命層の追随は「蒸留時に反映」として決定事項にあり、diff に含まれていない

**テスト**
- 既存のテストを直すか、同じ対象の既存のクラスに足しており、change ごとのクラスは無い。旧い振る舞いだけを確かめるテストも残っていない
- 間隔 4 つと、`Dp.Unspecified`・正負の無限大・負の値を組み合わせて見ている。適正な側の境目 (0.5dp・無限大の最小の幅) も見ている
- 有限でない値でのデバッグビルドの停止は、検出のテストと、停止の配線を見る既存のテスト (`invalidLayoutValueStopsInDebug`) の組で担保される。全件に停止のテストを足す必要は無い

**設計品質**
- core/ADR-0011 の方針に沿う
- 有限でない値が、実効値を通らずに使われる経路は無い。main で layout 値の間隔と最小の幅を読む箇所をすべて辿り、どれも `effective...` を読むことを確かめた
- NaN の判定は `Dp` の比較を避けて中の値で行い、理由がコメントにある
- 新しい抽象は判定の関数 2 つと実効値 1 つだけで、過剰な作りは無い
- 検査は構成のたびに短いリストを作るが、件数に依らず、項目ごとの経路には入らない

## 指摘事項

なし

## アクションプラン

実装側の作業は無い。蒸留のときに、決定事項の「蒸留時に反映」の行に従って `kasane/concepts/core/styling/collection-layout.md` の表とその下の「Android は有限でない値を検査しない」の段落、`kasane/concepts/android/architecture/compose-wrapper.md` の該当の行を直す。
