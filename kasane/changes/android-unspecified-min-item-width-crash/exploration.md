# Exploration: android-unspecified-min-item-width-crash

## 課題 / 動機

Android で、列の最小の幅に `Dp.Unspecified` (NaN) を渡すと (`KsColumns.Adaptive(Dp.Unspecified)`)、リリースビルドでも `IllegalArgumentException` で落ちる見込みである。不正な入力は、デバッグビルドで停止し、リリースビルドでは警告を出して表示を続ける方針 (core/ADR-0011) に合わない。

- 見つけた文脈: `ios-invalid-input-handling-gaps` の実装中 (2026-12-26)。リリースと同じ扱いにした一時的な Robolectric のテストで 1 回再現した (起票消化 backlog-20261226 の自律判断ログ (`kasane/backlog-runs/archive/2026-12-27-backlog-20261226/autopilot-log.md`) の `[発見]` の行)
- 該当箇所: `android/kscollectionview/src/main/` の `KsLayout.kt` の検査 (実際の原因は下の「調査」)
- 今の扱い: `kasane/concepts/core/styling/collection-layout.md` と、利用者向け Skill `kscollectionview-android` の `basics.md` に、リリースビルドでも例外になると書いてある
- iOS は、同じ検査を `ios-invalid-input-handling-gaps` で直してあり、`minItemWidth` が 0 以下か NaN なら警告を出して表示を続ける

調査 (下調べ 2026-12-27、起点 b4707e2。コードの読み取りで、動かしてはいない):

- 訂正: 起票の「NaN との比較が偽になるため、検査を通る」は `minItemWidth` では誤り。`Dp` の比較は片方が NaN だと 0 (等しい) を返すため、`<= 0.dp` は真になり、デバッグビルドでは今も停止する。リリースビルドで落ちるのは、検査の後の `coerceAtLeast(1.dp)` が NaN を残し、`GridCells.Adaptive` の要求で例外になるため
- 間隔の検査は `< 0.dp` なので NaN と無限大を通す。NaN は両ビルドとも警告なしで 0 と同じ。無限大は表示が崩れるか例外になる見込み (推測)
- リリースビルドの警告は構成の後に出すため、例外で終わる今は警告も出ない見込み (推測)
- ライブラリの Sample・利用者役に、こうした値を渡す箇所は無い

## 検討した選択肢 (却下案と理由を含む)



## 決定事項

起票消化 backlog-20261227 の委任の準備でオーナーが決めた (2026-12-27、「承認して始める」)。

- `minItemWidth` の `Dp.Unspecified` は、リリースビルドでは警告を出して 1dp として扱う。`KsCollectionView.kt` と `KsPrefetchDeclaration.kt` の両方で同じ実効値を使う
- 行間・列間・グループの間隔・見出しの下の間隔に、有限でない値 (`Dp.Unspecified`・無限大) を渡したときも不正な入力とする。デバッグビルドで停止、リリースビルドで警告を出して 0 として扱う (iOS と同じ)
- 今は警告なしで 0 として動いている `Dp.Unspecified` の間隔が、デバッグビルドで停止するようになることを受け入れる
- `minItemWidth` の無限大は 1 列のまま変えない。`contentPadding` は対象外 (iOS の決定と同じ)
- 蒸留時に反映: concepts — `core/styling/collection-layout.md` の不正な値の表と、`android/architecture/compose-wrapper.md` の該当の行

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

対象の決定は「決定事項」にある (起票消化 backlog-20261227)。下は起票時の疑問

- 間隔 (行間・列間・グループの間隔など) に `Dp.Unspecified` や有限でない値を渡したときも、同じように落ちるか。落ちるなら、あわせて検査するか
- `Dp.Infinity` (今は 1 列になる) を不正な値として扱うか。iOS の扱いに揃えるか
- 直したら、概念の文書と利用者向け Skill の記述 (追従は `docs-refresh`) も合わせる

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S。Android の検査の窓口だけに触れる見込み)
