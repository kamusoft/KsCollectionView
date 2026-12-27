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

調査 (ksn-autopilot 2026-12-27、起点 eaae044。修正前のコードに一時的な Robolectric のテストを足して動かした):

| 渡した値 | デバッグビルドの扱い | リリースビルドの扱い |
|---|---|---|
| `minItemWidth` が `Dp.Unspecified` | 停止 (`minItemWidth は 0 より大きい値で指定してください: Dp.Unspecified`) | 警告なしで `IllegalArgumentException` (`Provided min size should be larger than zero.`) |
| `minItemWidth` が無限大 | 1 列で表示 | 1 列で表示 |
| 4 つの間隔のどれかが `Dp.Unspecified` | 停止せず、0 と同じ配置 | 警告なしで 0 と同じ配置 |
| 行間・見出しの下の間隔が無限大 | 停止せず、配置が壊れる (項目の位置が約 -21 億 dp) | 同左。警告なし |
| 列間が無限大 | 停止せず、項目の幅が 0 になる | 同左。警告なし |
| グループの間隔が無限大 | 停止せず、0 と同じ位置 (次の見出しがすぐ下に来る) | 同左。警告なし |

- 下調べの見立ては、どれも実測と合った。間隔の無限大は、例外ではなく配置の崩れになる
- 原因の箇所: `KsCollectionView.kt:1265` と `KsPrefetchDeclaration.kt:150` の `minItemWidth.coerceAtLeast(1.dp)` が NaN を残す。後者は、列間が 0 のとき 0 での割り算の例外にもなる。間隔は `KsLayout.kt` の検査 (`< 0.dp`) と実効値 (`coerceAtLeast(0.dp)`) が NaN と無限大を通す

## 検討した選択肢 (却下案と理由を含む)

- `KsCollectionView.kt` と `KsPrefetchDeclaration.kt` のそれぞれで NaN を 1dp に直す: 採らない。同じ判断が 2 か所に分かれ、表示と先読みの列の幅が食い違いうる
- iOS と同じく、誤った値を置き換えた layout 値を入口で作って以降に渡す: 採らない。Android には、使う側が読む実効値 (`effectiveRowSpacing` など) がすでにあり、そこを直すほうが触る箇所が少ない
- 列数の警告の文も iOS に合わせる: 採らない。列数の扱いはこの変更で変わらない


## 決定事項

起票消化 backlog-20261227 の委任の準備でオーナーが決めた (2026-12-27、「承認して始める」)。

- `minItemWidth` の `Dp.Unspecified` は、リリースビルドでは警告を出して 1dp として扱う。`KsCollectionView.kt` と `KsPrefetchDeclaration.kt` の両方で同じ実効値を使う
- 行間・列間・グループの間隔・見出しの下の間隔に、有限でない値 (`Dp.Unspecified`・無限大) を渡したときも不正な入力とする。デバッグビルドで停止、リリースビルドで警告を出して 0 として扱う (iOS と同じ)
- 今は警告なしで 0 として動いている `Dp.Unspecified` の間隔が、デバッグビルドで停止するようになることを受け入れる
- `minItemWidth` の無限大は 1 列のまま変えない。`contentPadding` は対象外 (iOS の決定と同じ)
- 自律決定 (ksn-autopilot、根拠: 優先順 4・2): `minItemWidth` の実効値を `KsLayout.kt` に 1 つ置き、検査と同じ判定を使う。間隔の実効値も同じ形にする
- 自律決定 (ksn-autopilot、根拠: 優先順 1・2): 間隔と `minItemWidth` の警告の文は iOS と同じにする。間隔は、誤った項目の名前を 1 件の警告にまとめる (今は項目ごとに 1 件)。単位だけ 1dp と書く
- 自律決定 (ksn-autopilot、根拠: 優先順 1): 公開の説明コメントは、間隔に「0 以上の有限の値」と扱いを書き、`KsColumns.Adaptive` に、0 以下の値と `Dp.Unspecified` の扱い・1dp に満たない値の扱いを足す (iOS と同じ内容)
- 蒸留時に反映: concepts — `core/styling/collection-layout.md` の不正な値の表と、`android/architecture/compose-wrapper.md` の該当の行

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

なし (core/ADR-0011 の方針に実装を揃える変更)

## 未決の論点

なし。利用者向け Skill の記述 (`kscollectionview-android` の `basics.md` の不正な入力の表とその下の段落) の追従は、オーナーが頼んだときに `docs-refresh` で行う。

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: S (検査と実効値の窓口だけに触れる。公開 API の形は変えず、方針は core/ADR-0011 のまま)
