# Exploration: android-unspecified-min-item-width-crash

## 課題 / 動機

Android で、列の最小の幅に `Dp.Unspecified` (NaN) を渡すと (`KsColumns.Adaptive(Dp.Unspecified)`)、リリースビルドでも `IllegalArgumentException` で落ちる見込みである。不正な入力は、デバッグビルドで停止し、リリースビルドでは警告を出して表示を続ける方針 (core/ADR-0011) に合わない。

- 見つけた文脈: `ios-invalid-input-handling-gaps` の実装中 (2026-12-26)。リリースと同じ扱いにした一時的な Robolectric のテストで 1 回再現した (起票消化 backlog-20261226 の自律判断ログ (`kasane/backlog-runs/archive/2026-12-27-backlog-20261226/autopilot-log.md`) の `[発見]` の行)
- 該当箇所: `android/kscollectionview/src/main/` の `KsLayout.kt` の検査。NaN との大小の比較が偽になるため、検査を通る
- 今の扱い: `kasane/concepts/core/styling/collection-layout.md` と、利用者向け Skill `kscollectionview-android` の `basics.md` に、リリースビルドでも例外になると書いてある
- iOS は、同じ検査を `ios-invalid-input-handling-gaps` で直してあり、`minItemWidth` が 0 以下か NaN なら警告を出して表示を続ける

## 検討した選択肢 (却下案と理由を含む)



## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

未探索 (簡易起票)

- 間隔 (行間・列間・グループの間隔など) に `Dp.Unspecified` や有限でない値を渡したときも、同じように落ちるか。落ちるなら、あわせて検査するか
- `Dp.Infinity` (今は 1 列になる) を不正な値として扱うか。iOS の扱いに揃えるか
- 直したら、概念の文書と利用者向け Skill の記述 (追従は `docs-refresh`) も合わせる

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S。Android の検査の窓口だけに触れる見込み)
