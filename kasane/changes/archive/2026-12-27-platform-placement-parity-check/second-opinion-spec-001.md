# セカンドオピニオン: platform-placement-parity-check (spec-001)
**相方**: codex / **label**: so-spec-platform-placement-parity-check-001 / **日付**: 2026-12-26 / **対象**: 提案一式 (proposal / design / specs / tasks / ui/brief.md)
---
実装前に修正が必要です。特に、iOS では更新後の着地と一方向の動きが両立しないケースがあり、Android では既存の補正方式を維持したまま保証できる着地精度が定まっていません。

### Major

1. **更新後の行き先が進行方向の反対側に移ったとき、契約を同時に満たせません。** 前方へ移動中に対象を現在位置より手前へ並べ替えると、新しい位置に着くには反転が必要です。自己サイズの確定や表示範囲の縮小でも起こり得ます。反転が必要になった場合に、現在位置で終了するか、新しい位置への補正を許すかを決め、更新によるセルの移動と命令によるスクロールをどう判定するかも Scenario に明記してください。 [design.md:38](kasane/changes/platform-placement-parity-check/design.md#L38) · [collection-interaction/spec.md:49](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L49)

2. **Android の着地保証が、維持する補正方式より強く書かれています。** 現行コードは、到着後の残差が 4 dp 以下か逆方向なら補正しません。対象が画面外なら、以前表示した項目でも実測高を再利用せず、可視項目から推定します。このため、内側に収まる項目でも着地がずれ得ますし、一度表示した高い項目を再び画面外から送るケースも、仕様の例外から外れています。末尾命令を含めて許容差と推定時の例外を定めるか、補正方式の変更を範囲に入れてください。以前表示した高い項目への再移動と、推定が実測を上回る場合・下回る場合を検証対象にしてください。 [collection-interaction/spec.md:9](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L9) · [proposal.md:33](kasane/changes/platform-placement-parity-check/proposal.md#L33) · [KsScrollCommandReceiver.kt:196](android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsScrollCommandReceiver.kt#L196) · [KsScrollCommandReceiver.kt:253](android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsScrollCommandReceiver.kt#L253)

3. **固定見出しへの着地で、見出しが押し上げられている場合の基準が食い違います。** デルタスペックは固定中の見出しの実際の下端を基準にしますが、設計表の `max(T, S + P)` は見出しが安全領域の境目に留まっているときの式です。iOS のレイアウトはグループ末尾で見出しを押し上げるため、両者は異なる値になります。着地候補で描画される見出しの下端を使うのか、固定位置を基準とするのかを統一し、短いグループや次の見出しとの境界で検証してください。 [design.md:21](kasane/changes/platform-placement-parity-check/design.md#L21) · [collection-interaction/spec.md:7](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L7) · [KsCompositionalLayout.swift:212](ios/Sources/KsCollectionView/KsCompositionalLayout.swift#L212)

4. **命令を待たせる復元経路が一部しか定義されていません。** 設計は塊の件数が変わる適用の遅延復元を挙げています。現行 iOS には、コンテナの変更で列数だけが変わり、塊の件数は変わらない場合にも別の遅延復元があります。既存の Scenario は塊の区切りが変わるケースに限られるため、先に実行した命令をこの復元が上書きする競合を検出できません。命令の実行を、適用と両方の復元の完了または無効化に結び付け、塊の件数が変わらない列数変更も検証してください。 [design.md:78](kasane/changes/platform-placement-parity-check/design.md#L78) · [collection-interaction/spec.md:84](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L84) · [KsCollectionViewController.swift:1696](ios/Sources/KsCollectionView/KsCollectionViewController.swift#L1696)

5. **差し替えを優先する Scenario が、ページングの既存契約より広く読めます。** 末尾で次ページを追加し、その更新で状態が終端になっても、直前が追加読み込み中なら ADR-0021 により末尾には留めません。一方、同じ配列で取り直しが終わる場合にも、現行 iOS は先頭へ戻る経路を持ちます。現在の Scenario は前者を一律に末尾へ留めるように読め、後者を検証できません。差し替え直前の状態で分岐し、終端済みの一覧への挿入、最後のページの到着、同値配列での取り直し完了をそれぞれ明記してください。 [collection-interaction/spec.md:74](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L74) · [00021 のページング位置決定](kasane/decisions/core/0021-paging-position-on-replacement.md#L27) · [KsCollectionViewController.swift:1280](ios/Sources/KsCollectionView/KsCollectionViewController.swift#L1280)

6. **スクロール要件の `Side Effects: なし` には、次ページ要求が漏れています。** iOS はスクロールのたびにページングを再判定し、条件を満たすと `onLoadMore` を起動します。Android もスクロール後の配置を観測して同じ判定を行います。これは画面位置の変更に加え、別の能力を起動して要求の実行状態を変える既存の効果です。両スクロール要件の `Side Effects` に条件付きの次ページ要求を記載し、命令の途中でしきい値に達するケースの期待結果を定めてください。 [collection-interaction/spec.md:15](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L15) · [collection-interaction/spec.md:57](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L57) · [KsCollectionViewController.swift:438](ios/Sources/KsCollectionView/KsCollectionViewController.swift#L438) · [KsCollectionView.kt:539](android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsCollectionView.kt#L539)

### Minor

7. **無効な ID と未接続の命令に対する契約がデルタスペックにありません。** どちらも実装が受け付ける状態を判定して無視します。特に「次の命令」の記述には、設計で決めた「存在しない ID なら先行命令を継続する」という例外がありません。`Requires` に接続済みであることと、ID が反映後の配列に存在することを記載し、未接続・接続解除後の no-op と、無効な ID で先行命令が中断されない Scenario を追加してください。 [collection-interaction/spec.md:55](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L55) · [design.md:45](kasane/changes/platform-placement-parity-check/design.md#L45) · [collection-interaction.md:68](kasane/concepts/core/core-model/collection-interaction.md#L68)

8. **ヘッダー全体が見えるという受け入れ基準には、高さの前提が必要です。** 画面外で伸びたヘッダーが、上の余白を除いた表示可能な高さを超える場合、先頭へ正しく着地しても全体は見えません。先頭位置を判定する Scenario では、コンテンツ上端と表示範囲上端の一致を確認してください。全体の可視性も確認するなら、収まる高さを GIVEN に指定してください。 [collection-interaction/spec.md:37](kasane/changes/platform-placement-parity-check/specs/collection-interaction/spec.md#L37)

9. **複数の子を直接渡したヘッダーの適用範囲が曖昧です。** 提案では、複数の中身を iOS が縦に並べ、Android が重ねる差を対象外としています。デルタスペックは「中身」が中央に現れると一律に規定しており、複数の子それぞれを合わせるのか、まとまりの外接範囲を合わせるのかが読み取れません。単一ルートを保証対象とするか、複数の子を直接渡す場合の水平位置まで定めるかを明記してください。 [proposal.md:34](kasane/changes/platform-placement-parity-check/proposal.md#L34) · [collection-layout/spec.md:5](kasane/changes/platform-placement-parity-check/specs/collection-layout/spec.md#L5)

`tasks.md` に `kasane/decisions/`・`handbook/`・`concepts/` の書き換えを求める実装タスクはありません。レビューは静的読解のみで、ビルド・テストの実行やファイルへの書き込みは行っていません。

## 突き合わせ結果

相手はホスト側の自己レビュー (チェックリスト通過。指摘の残りなし)。

| # | 採否 | 反映 |
|---|---|---|
| 1 | 採用 | 途中の更新で行き先が反対側へ移ったときは、新しい位置に着くことを優先して向きを変えてよい、と spec と design の表に書いた (優先順の 2: 位置は表示に当てた配列で決まる core/ADR-0007 の順序の約束に揃えた) |
| 2 | 採用 | Android の補正の決まり (逆向きと 4dp 以下は残す) と、画面の外の高い項目を例外として明記した。補正方式の変更は範囲に入れない (優先順の 4) |
| 3 | 不採用 | 項目を S + P に置く位置では、グループの下端が項目の下端より下にあるため見出しは押し上げられず、式は常に描かれる見出しの下端と一致する。その理由を design に足した |
| 4 | 採用 | 列数だけが変わる復元の経路を design に足し、Scenario を塊の区切りが変わる / 変わらないの両方にした |
| 5 | 採用 | 差し替えの Scenario を、端に留める・留めない・取り直しの結果の 3 つに分けた |
| 6 | 採用 | 両方の Requirement の Side Effects に次ページ要求を足した。条件と回数は変えない |
| 7 | 採用 | Requires と、無効な命令の Scenario を足した |
| 8 | 採用 | ヘッダーの高さの前提を GIVEN に足した |
| 9 | 採用 | 対象を 1 つの部品の中身に絞った (2 つ以上の並べ方は Non-Goals のまま) |
