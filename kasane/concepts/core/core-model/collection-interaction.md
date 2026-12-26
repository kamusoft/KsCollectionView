---
type: concept
title: コレクションの操作とスクロール制御
description: onItemTap / onItemLongTap / touchFeedback の発火規則と、KsScrollController によるスクロール命令の順序保証・着地の位置・命令の途中で一覧が変わったときの動き (iOS / Android 共通)
tags: [core-model, interaction, scroll]
timestamp: 2026-09-26
---

# コレクションの操作とスクロール制御

この文書を読むと、項目のタップ・長押しがいつ発火していつ発火しないか、そしてスクロール命令がデータ更新とどう順序づけられ、指定した位置にどう着地するかが分かる。項目モデルは [collection-items](collection-items.md) を先に読むと分かりやすい。契約は両プラットフォーム共通。

## 目的

リスト・グリッドで定型的に必要になる「項目のタップ」「長押し」「特定の項目や端へのスクロール」を、テンプレートの中に手書きさせずに DSL の語彙として提供する (core/ADR-0007、core/ADR-0009)。

## 公開 API

```swift
KsCollectionView(items) { item in Row(item) }
    .onItemTap { item in select(item) }
    .onItemLongTap { item in showMenu(item) }
    .touchFeedback(color: .accentColor.opacity(0.2))
    .scrollController(controller)   // KsScrollController を View の外で保持する
```

```kotlin
val controller = rememberKsScrollController()   // Composable が持つ場合。ViewModel が持つなら KsScrollController() を直接生成する
KsCollectionView(
    items = items, key = { it.id },
    onItemTap = { item -> select(item) },
    onItemLongTap = { item -> showMenu(item) },
    touchFeedbackColor = MaterialTheme.colorScheme.primary,
    scrollController = controller,
) { template { item -> Row(item) } }
```

`KsScrollController` はどちらのプラットフォームでもプレーンなオブジェクト (`KsScrollController()` で生成できる) で、View のライフサイクルに依存せず ViewModel が所有してよい。

| 命令 | Swift | Kotlin |
|---|---|---|
| ID の項目へ | `scrollTo(id:position:animated:)` | `scrollTo(id, position, animated)` |
| 先頭 / 末尾へ | `scrollToStart(animated:)` / `scrollToEnd(animated:)` | `scrollToStart(animated)` / `scrollToEnd(animated)` |
| 位置 | `KsScrollPosition.start` / `.center` / `.end` | `KsScrollPosition.Start` / `Center` / `End` |

## 保証すること

### タップと長押し

- **タップされた要素が型付きで渡る**。コールバックの引数は配列の要素そのもの。
- **ハンドラを宣言した項目だけがフィードバックを出す**。`onItemTap` も `onItemLongTap` も無い項目は、タッチしてもハイライトしない。既定のフィードバックはプラットフォーム標準の塗り (iOS はハイライト、Android は material3 の ripple — android/ADR-0003)。
- **セル内の操作要素が優先される**。テンプレート内の `Button` / `Toggle` がタッチを処理したときは、項目のタップコールバックもフィードバックも発火しない。セル背景の余白をタップしたときだけ項目タップになる。
- **タップと長押しは排他**。長押しが成立したタッチでは `onItemTap` は発火しない。
- **並べ替えのスイッチが有効の間は、長押しは並べ替えの操作になる** (core/ADR-0031)。`onItemLongTap` は動かせない項目も含めて発火せず、並べ替えのスイッチを無効に戻すと元どおり発火する。`onItemTap` は並べ替えのスイッチによらず発火する ([collection-reorder](collection-reorder.md))。
- **その間は `onItemLongTap` をハンドラに数えない**。`onItemLongTap` だけを宣言した項目は、タップしてもフィードバックを出さない。
- **完全に透明な色を指定すると、両プラットフォームともフィードバックが出ない** (core/ADR-0038)。コールバックはそのまま発火するため、アプリが選択の表示を自前で描くときにフィードバックだけを消す手段になる。プラットフォームごとの扱いは「指定した色の濃さの決まり方」の節。

### スクロール命令

- **命令はデータ反映後に実行される** (core/ADR-0007)。配列の末尾に要素を追加して同じ処理内で `scrollToEnd()` を呼ぶと、追加後の末尾まで到達する。実行前に対象要素が削除されていれば no-op。
- **並べ替えのドラッグ中に受けた命令は、ドラッグが終わって配列を表示に当てた後に実行する**。指の下の一覧を命令で動かさないためで、受けた順は保たれる ([collection-reorder](collection-reorder.md))。
- **命令は呼んだ順に取り出され、取りこぼされない**。次の命令の実行開始時に先行するアニメーションは中断されるため、最終位置は最後の命令のものになる。
- **アニメーションは一方向で着地する**。`Center` / `End` 指定でも、対象を行き過ぎてから戻る動きにならない。例外は「命令の途中で起きること」の節にある。Sample「スクロール制御」で実機確認済み (観測点は [実行時挙動の検証規約](../../../handbook/cross/runtime-behavior-verification.md))。
- **グループをまたいで解決される**。ID と末尾への命令は、グループ (iOS では内部の塊も) の区切りに依らず同じに解決される。
- **未接続・接続解除後・存在しない ID への命令は no-op**。クラッシュも例外も出ない。対象の削除と命令が競合して正当に起きうるため不正入力とは扱わず、debug でも assertion ではなく警告ログに留める。1 つのコントローラを複数の `KsCollectionView` に接続した場合は最後の接続だけが有効 (debug では警告ログ)。

### 命令の着地の位置

位置の基準は、一覧の表示範囲から上下の `contentPadding` ([collection-layout](../styling/collection-layout.md)) を除いた範囲である。この節では「内側」と呼ぶ。着地の位置は、末尾への命令の行き先を除いて両プラットフォームで同じで、アニメーションの有無・行や見出しの高さの不揃い・送る距離によらない (例外は下の「アニメーションつきで残るずれ」)。

| 命令 | 条件 | 着地の位置 |
|---|---|---|
| 項目へ、`start` | 項目のグループの見出しが固定されない | 項目の上端が内側の上端 |
| 項目へ、`start` | 項目のグループの見出しが固定される | 固定中の見出しの下端と、上の `contentPadding` の下端のうち、低い位置にあるほうのすぐ下 |
| 項目へ、`center` / `end` | 項目の高さが内側に収まる | 項目の中央 / 下端が、内側の中央 / 下端 |
| 項目へ、`center` / `end` | 項目の高さが内側に収まらない | `start` と同じ位置。読み始めが見える |
| 先頭へ | — | コンテンツの先頭。上の `contentPadding` とルートのヘッダーも見える |
| 末尾へ (iOS) | — | 最後の項目の下端が内側の下端。高い項目でも下端を合わせる。ルートのフッターはその下に続く。項目が 0 件なら何もしない |
| 末尾へ (Android) | — | 最後の lazy 要素 (ルートのフッターがあればその枠) の下端が内側の下端。高い要素でも下端を合わせる。項目が 0 件でもフッターまで送る |

位置はスクロールできる範囲に収める。先頭・末尾付近の項目はスクロールの端で止まり、中身が一覧より短ければ動かない。

一覧をバーの裏まで広げたとき、固定中の見出しは安全領域の境目 (バーのすぐ下) で止まるので、その下に置く項目もバーに隠れない。見出しを固定しない一覧では安全領域は位置に入らない。バーの分を `contentPadding` に入れておくと、送った項目がバーの裏に隠れない。

### アニメーションつきで残るずれ

画面の外の項目へアニメーションつきで送るときは、一方向で着地することを優先し、次のずれを残す。高い項目で残ったときは、項目の上端が画面の上へ外れ、読み始めが見えない。

| プラットフォーム | 残るずれ |
|---|---|
| iOS | 上下の `contentPadding` が無い一覧で、まだ一度も表示していない、内側に収まらない高さの項目へ `center` / `end` で送ると、`start` の位置に直らず、中央 / 下端を合わせた位置で止まることがある |
| Android | 内側に収まらない高さの項目へ `center` / `end` で送ると、`start` の位置に直らず、中央 / 下端を合わせた位置で止まることがある |
| Android | 着いた後、行き過ぎた分を戻す補正と、4dp 以下の補正はしない。項目の高さは着くまで見積もりなので、その分だけずれて止まることがある |

### 命令の途中で起きること

アニメーションつきの命令の途中に次の命令を出すと、両プラットフォームとも、その場から次の行き先へ動く。存在しない ID への命令なら、先の命令がそのまま着地する。

iOS では、途中で一覧が変わったときの動きも決まっている。対象は、ライブラリが自前で進める命令である (上か下に `contentPadding` がある一覧の命令・固定中の見出しの下へ送る命令・先頭への命令など。全部の条件は [iOS コレクションエンジン](../../ios/architecture/collection-engine.md))。ほかの命令は UIKit の標準の動きに任せる。それらと Android では、同じ条件を確かめていない。

| 出来事 | 動き |
|---|---|
| 配列・`contentPadding`・layout 値・一覧の大きさ・行の高さが変わり、行き先の項目は残る | 新しい値での位置に着く。行き先が進む向きの反対側へ移ったときだけ、向きを変える。末尾への命令は、命令の時点で最後だった項目に着く |
| 行き先の項目が消える | その場で止まる |
| 端を表示しているところへ、その端に項目が入る差し替えが届く (core/ADR-0018) | 命令はそこで終わり、差し替えの後もその端を表示する |
| 取り直しの結果が届く (core/ADR-0021) | 命令はそこで終わり、先頭を表示する |
| 利用者が一覧に触れる | その場で止まる |

命令が続く差し替えは、差分のアニメーションを付けずに反映される。命令が終わる差し替えの見せ方は、ふだんと変わらない。

## してはいけないこと

- スクロール命令を「反映前のデータで実行してほしい」と期待しない。命令は常に反映後に解決される。
- `KsScrollController` の API をメインスレッド以外から呼ばない (iOS は MainActor、Android はメインスレッドで debug assertion)。
- `touchFeedbackColor` に同じ生値を渡せば両プラットフォームで同じ見え方になると期待しない (「指定した色の濃さの決まり方」の節)。

## 指定した色の濃さの決まり方 (core/ADR-0037)

`touchFeedback(color:)` / `touchFeedbackColor` に指定した色の濃さは、プラットフォームごとに決まり方が違う。ライブラリは両プラットフォームの濃さをそろえる加工をしない。

| | iOS | Android |
|---|---|---|
| 指定した色の使われ方 | 不透明度を含めてそのまま、セル全面の塗りにする | material3 の `ripple` に渡す。色みだけが使われる |
| 濃さを決めるもの | 利用者が渡した色の不透明度 | 標準の波紋。渡した色の不透明度は濃さに効かない (不透明な色と半透明の色で、押している間の見え方は同じになる) |
| 不透明な色を渡したとき | 押している間、項目の中身が隠れる | 中身は読めるまま |
| 完全に透明な色 (不透明度がちょうど 0) を渡したとき | 透明な塗りになり、何も見えない | 波紋に渡さず、フィードバックを出さない。キーボードなどで項目を選んだときのフォーカスの表示も出ない (core/ADR-0038)。`Color.Unspecified` は色の指定が無いことを表す値なので透明として扱わず、標準の波紋になる |
| ほとんど透明な色 (不透明度が 0 より大きい) を渡したとき | 指定どおりの薄い塗り | 標準の濃さの波紋 |

両プラットフォームで近い見え方にしたいときは、半透明の色を渡す。Sample「リスト」は両プラットフォームにアクセントの 10% を渡しており、iOS は 10% のまま、Android は約 8〜9% の濃さで出る (Android 16 のエミュレータの画素。Android 10・11 では測っておらず、濃さは Material と OS の版で違いうる)。

## 用語

- **項目タップ**: セル背景 (テンプレートが操作要素を置いていない領域) へのタップ。
- **フィードバック**: タッチ中にセル全面へ表示される塗り。
- **位置 (position)**: 対象項目を、上下の `contentPadding` を除いた表示範囲のどこに置くか。`start` = 先頭揃え、`center` = 中央、`end` = 末尾揃え。
- **一方向で着地する**: 動いている間、見えている項目が、行き過ぎてから戻る動きをしないこと (行き先が反対側へ移ったときを除く)。

## 関連

- [collection-items](collection-items.md) — 差分反映の単位 (スクロール命令の順序保証はこれに乗る)
- [collection-layout](../styling/collection-layout.md) — `contentPadding` (位置指定の基準になる表示範囲)
- [collection-reorder](collection-reorder.md) — 並べ替えのスイッチが有効の間の長押しと、ドラッグ中のスクロール命令の扱い
- [iOS コレクションエンジン](../../ios/architecture/collection-engine.md) — hitTest による操作要素判定と、差分の適用の後に実行するコマンドキュー、自前で進める命令のスクロール
- [Android Compose ラッパー](../../android/architecture/compose-wrapper.md) — `combinedClickable` + ripple と、コンポジション後に最新配列で解決するコマンドキュー
- core/ADR-0007 (スクロール制御)、core/ADR-0018・0021 (端への挿入と取り直しの結果の置き方)
- core/ADR-0009 (タップ・ハイライト)、core/ADR-0031 (並べ替えのスイッチと長押し)、core/ADR-0037 (タップしたときの色の濃さの決まり方)、core/ADR-0038 (完全に透明な色ではフィードバックを出さない)、android/ADR-0003 (material3 依存と ripple)
