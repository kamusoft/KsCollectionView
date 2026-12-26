# 一致検証: no-item-placeholder-overlaps-tall-header (001 回目)

**日付**: 2026-12-26
**判定**: INVALID

❌ は 2 件。1 件は実装の乖離 (iOS。静的に確認、実行は未確認)、1 件はテストの欠落。

## 対応表

パスの略記:

- `ios/` = `ios/Sources/KsCollectionView/`、`android/` = `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/`
- iT = `ios/Tests/KsCollectionViewTests/KsEmptyDisplayTests.swift`、aT = `android/kscollectionview/src/test/kotlin/jp/kamusoft/kscollectionview/KsEmptyDisplayTest.kt`

状態の付け方: どちらのプラットフォームのテストも Scenario を表現していなければ ❌。片方にだけ足りない部分があるものは ✅ とし、足りない部分を下の「片側だけの不足」に書く。

### Requirement: 0 件の表示は中身の一部として並ぶ

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 | `ios/KsEmptyDisplayPlacement.swift:22`、`ios/KsCompositionalLayout.swift:34`、`ios/KsCollectionViewController.swift:2215`、`android/KsEmptyDisplay.kt:71`・`:79`・`:154`・`:177`、`android/KsCollectionView.kt:692`・`:907` | iT:21、aT:63 (表の計算) | ✅ 一致 |
| ヘッダーもフッターも無い一覧 | 同上 | iT:59・iT:116、aT:166・aT:195 | ✅ 一致 |
| 低いヘッダーとフッターのある一覧 | 同上 | iT:59、aT:118 | ✅ 一致 |
| 片方だけがある一覧 | 同上 | iT:59 (安全領域)・iT:21 (余白)、aT:166・aT:195 | ✅ 一致 |
| 見えている範囲より高いヘッダー | 同上 | iT:59・iT:100、aT:118 | ✅ 一致 |
| 見えている範囲に収まらない高さの表示 | 同上 | iT:116、aT:195 | ✅ 一致 |
| 出す表示が無い状態 | `ios/KsCollectionViewController.swift:2170`、`android/KsPaging.kt` の `hasEmptyDisplay` | iT:59・aT:118 は、差し替えた一覧の待機だけ。差し替えていない失敗・終端のフッターの位置を見るテストが無い | ❌ テストの欠落 (実装は読解の範囲で一致) |
| 0 件の表示は中身の一部として並ぶ — Side Effects | 表示の状態だけを変える | - | ✅ 一致 (なし) |

### Requirement: 0 件の表示は切り替わりと大きさの変化に追従する

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (位置の保ち方、ヘッダーの中身の状態) | `ios/KsCollectionViewController.swift:2274`・`:915`、`android/KsPositionKeeper.kt:145` | iT:142・iT:230・iT:291、aT:393・aT:411 | ✅ 一致 (下の「読みが分かれる点」を参照) |
| 0 件から項目が届く | 同上 | iT:249、aT:364 | ✅ 一致 |
| 先頭を表示中に 0 件から項目が届く | 同上 | iT:249・iT:303、aT:364・aT:343 | ✅ 一致 |
| 項目が無くなる | 同上 | iT:271、aT:426 | ✅ 一致 |
| ヘッダーの途中を見ている間に項目が無くなる | 同上 | iT:271 (位置 150)、aT:450 | ✅ 一致 |
| 状態だけが変わる | `ios/KsCompositionalLayout.swift:40`、`android/KsCollectionView.kt:938` | iT:59・iT:230、aT:320 | ✅ 一致 |
| ヘッダーの高さが変わる | `ios/KsCollectionViewController.swift:2215`、`android/KsEmptyDisplay.kt:154` | iT:142、aT:269 | ✅ 一致 |
| フッターの高さが変わる | 同上 | iT:192、aT:269 | ✅ 一致 |
| 一覧の大きさと余白が変わる | 同上、`ios/KsCollectionViewController.swift:472` | iT:209、aT:269・aT:166 | ✅ 一致 |
| 0 件の表示が自分で高さを変える | `ios/KsPagingPlaceholderView.swift` の `layoutSubviews`、`android/KsEmptyDisplay.kt:154` | iT:173、aT:269 | ✅ 一致 |
| 0 件の表示は切り替わりと大きさの変化に追従する — Side Effects | 表示の状態とスクロールの位置だけを変える | - | ✅ 一致 (なし) |

### Requirement: 0 件の表示とヘッダー / フッターの操作は互いを妨げない

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| 要件の本文 (表示の中の操作を行える) | `ios/KsCollectionViewController.swift:2209` | 余白の枠と重なる場合のテストは無い | ❌ iOS で乖離 (実行は未確認) |
| 高いヘッダーと再試行 | 同上、`android/KsCollectionView.kt:907` | iT:328 と `ios/Tests/KsCollectionViewTests/KsPagingDisplayTests.swift:301`、aT:471 | ✅ 一致 |
| 引っ張っている間 | 既存の引っ張りの処理 | iT:346、aT:484 | ✅ 一致 |
| 0 件の表示とヘッダー / フッターの操作は互いを妨げない — Side Effects | 再試行と取り直しの呼び方は変えていない | 既存の再試行・引っ張りのテスト | ✅ 一致 (なし) |

## ❌ の見立て

1. **要件「操作は互いを妨げない」(iOS)**: 実装を直すべき。ヘッダーもフッターも無い一覧で上下の `contentPadding` が大きいと、余白の枠が 0 件の表示の手前に重なり、再試行のタッチを受け取る。変更前は表示が最前面にあり押せた。詳細と再現の手順は `review-001.md` の Major
2. **Scenario「出す表示が無い状態」**: テストを足すべき。差し替えていない一覧で、待機・失敗・終端のフッターの位置を確かめる

どちらも deviation.md に記録は無い。

## 片側だけの不足

❌ にはしないが、片方のプラットフォームのテストが Scenario の一部を表現していない。

| Scenario | 不足 |
|---|---|
| 状態だけが変わる | iOS は「途中の位置を経ずに」を見ていない (最終の位置だけ) |
| ヘッダーの高さが変わる | Android は「ヘッダーの内側の状態だけで変える」場合が無い |

## 読みが分かれる点

iOS は、0 件のまま状態が取り直し中から抜ける更新で、先頭へ送った直後に元の位置へ戻す (`ios/KsCollectionViewController.swift:382`)。変更前は先頭を表示していた。デルタスペックの「それ以外の置き直しでは、スクロールした位置を保つ」に従うと一致、「直前の状態が取り直し中・Pull to Refresh の間のときの置き方は変わらない」に従うと乖離になる。後者の文は項目が届いたときの段落にあるため ❌ にはしていない。どちらを採るかの判断を求める (`review-001.md` の 1 つめの Minor)。

## 追加検査

- tasks.md: 3.4 (テスト 4 系統の全件と lint) だけが未完了で、チェックも付いていない。虚偽のチェックは見つからなかった。1.4・2.4 は、上のテストの欠落を除いて実体がある
- 逆流: なし。`a500df3..HEAD` で proposal.md・specs/・承認モックは変わっていない (ui/brief.md は照合結果の追記だけ)
- 未記録の乖離: ❌ の 1
- 付随修正: 高さの補間の直しは deviation.md に記録済み。確かめるテストは aT:303
- 旧い表明の残り: 旧い置き場 (ヘッダーに重ねて手前に出す) を確かめるテストは、両プラットフォームとも消えている
- UI: 承認モックの記録と照合結果がある。モック 4 枚と両プラットフォームの画像 8 枚を見比べ、配置と色の食い違いは無かった
- テストの全件: **未確認**。別に実行中のため、この検証では流していない。関わる iOS のクラスと Android 本体の全件が成功したという報告は受けているが、自分では確かめていない。VALID にするには、全件の結果と件数の確認も要る
- lint: コメント規約・ローカルの絶対パス・識別子の 3 種を流し、違反は 0 件
