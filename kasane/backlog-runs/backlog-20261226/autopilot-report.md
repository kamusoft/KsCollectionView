# 自律実行の報告: backlog-20261226 (2026-12-27)

起点: `develop` の `8d2efea` / 統合ブランチ: `autopilot/backlog-20261226` / 止めた理由: 全項目が完了か保留
項目: 完了 5 / 保留 1 / ksn-conductor の起動 11 回 / 予算の上限 18 回

## 完了条件
| # | 条件 | 判定 | 根拠 |
|---|---|---|---|
| 1 | 対象の各項目の状態表の行が `完了` か `保留` | 満たす | `autopilot-state.md` (完了 5・保留 1) |
| 2 | 統合確認のビルドとテストが統合ブランチの先頭で通り、所要時間の上限に収まる | 満たす (余裕は小さい) | 先頭 `2141d0a` で、iOS 本体 642・iOS Sample 48・Android 本体 547・Android Sample 164 件、失敗 0・スキップ 0。4 系統の合計は 9 分 46 秒 (上限 10 分)。測ったときは、同じ機械で別のプロジェクトの処理が重なっていた。重なりの無い測定では 8 分 8 秒 (開始時は 7 分 55 秒)。lint と `scripts/ci/` の検査も違反なし |

## 項目ごとの結果
| 項目 (change-id) | 級 | 結果 | 原因と直し方 | レビュー / verify | マージの SHA |
|---|---|---|---|---|---|
| ios-root-header-height-not-remeasured | S | 完了 | 表示中にルートのヘッダー / フッターの中身の高さが変わっても、枠が前の高さのまま残って中身が切れていた。中身を外さずに測り直して枠を合わせるようにした | review-006 APPROVED / 対象外 | `82a63b3` |
| ios-adaptive-color-settings-before-ios-18 | S | 保留 | 利用者の使い方 (SwiftUI の画面に置いた一覧) では、iOS 17.5 でも再現しなかった。本体は変えていない | 対象外 | — |
| ios-invalid-input-handling-gaps | S | 完了 | リリースビルドで、誤ったレイアウトの値 (最小の幅 0・有限でない間隔など) が落ちるか、警告なしに続いていた。同じテンプレートのキーの二重登録とあわせて 1 つの窓口で検査し、デバッグビルドでは停止、リリースビルドでは警告を出して表示を続ける | review-002 APPROVED / 対象外 | `0c1b402` |
| android-sample-status-bar-contrast | S | 完了 | Sample が上端のアイコンの明暗を指定しておらず、Android 15 以降で明るい下地に白い時刻と電池が載っていた。`enableEdgeToEdge()` を呼んで Sample の外観に合わせ、README の 6 枚を撮り直した | review-001 APPROVED / 対象外 | `8665b75` |
| no-item-placeholder-overlaps-tall-header | M | 完了 | 項目が 0 件のときの表示を画面の真ん中に重ねていたため、高いヘッダーの操作を隠していた。ヘッダーとフッターの間に中身の一部として置いた (両プラットフォーム) | review-005 APPROVED / verify-003 VALID / 相方のレビュー 4 回 | `64edf82` |
| platform-placement-parity-check | L | 完了 | iOS のスクロールの命令は余白や固定の見出しを知らない動きに任せていて着地がずれ、Android は幅の狭い中身を左端・左上に置いていた。命令を余白の内側に一方向で着地させ、狭い中身を中央に揃えた | review-007 APPROVED / verify-002 VALID / 相方のレビュー 5 回 | `8f126c8` |

platform-placement-parity-check は、委任状の推定では M だったが、3 つの能力と両プラットフォームにまたがるため、担当が L とした。verify-002 の後に、本体の直しが 1 か所入っている (差分レビュー review-007 と全件のテストは通した)。

## 所要時間と見張り
| 項目 | 所要 | 最長のワーカー | 見張りの知らせ (続行 / 絞った / 止めた) | 何があったか |
|---|---|---|---|---|
| ios-root-header-height-not-remeasured | 173 分 | 独立レビュー 21 分 | 1 / 0 / 0 | レビューが 6 周 (4 周目までは毎回別の組み合わせの不具合) |
| platform-placement-parity-check | 229 分 | 実装 22 分 | 4 / 0 / 0 | レビューが 7 周。4〜6 周目が同じ箇所に集まったため、メインが終わりの条件を決め、原因への直しを最後の 1 回として通した |
| ほかの 4 項目 | 11〜73 分 | 独立レビュー 5 分 | 0 / 0 / 0 | — |

見張りが効いていなかった区間: なし

## 片付け
- 残した worktree: なし
- ゴミ箱に入れた DerivedData: なし (worktree と一緒に消えた)
- 残している端末: この実行で作ったシミュレータ 6 台とエミュレータの定義 3 つ (名前はどれも `ksn-backlog-20261226-` で始まる)。保留の続きで使えるように残してある。記録のアーカイブのときに消す
- 事前点検での出来事: 片付けの確認で、アーカイブ済みの change 4 件の空のフォルダ (`ui/verification/`) を消し、作り直した。ファイルは含まれていなかった

## オーナーに判断してほしいこと

### 保留: ios-adaptive-color-settings-before-ios-18 (iOS 17 のダークで、指定した色がライト用のまま出る)
- 位置: 起票消化の 6 項目のうちの 1 件。本体は変えていない。記録は、項目のブランチ `autopilot/backlog-20261226--ios-adaptive-color-settings-before-ios-18` の exploration.md と evidence/ios17-hosted-measurement.md
- 発見: 一覧を SwiftUI の画面に置く使い方では、iOS 17.5 でも、区切り線・タップしたときの色・Pull to Refresh の色が外観どおりに切り替わった (外観の変え方 4 通り)。ライトの値に固定されるのは、内部のコントローラを UIKit の画面に直接置いたテストと、起票のもとになった単体の実行ファイルだけで、利用者はこの状態を作れない
- 既知の材料: iOS 17.5 では、既存のテスト 1 件 (`KsLoadingIndicatorColorTests`) が、この置き方のために落ち続けている。iOS 16 と実機は確かめていない
- 選択肢:
  - **A (推奨)**: 本体は変えず、落ちるテスト 1 件を、一覧を SwiftUI の画面に置く形に直す。iOS 17.5 のテストが全件通る状態に戻る見込み (まだ直して流してはいない)
  - B: 何も変えずに起票を破棄する。iOS 17.5 で 1 件の失敗が残る
  - C: 最初の決定どおり本体を直す。利用者から見える結果は変わらず、iOS 17 だけの分岐が本体に増える
- 決めないとどうなるか: 利用者への影響は無い。iOS 17.5 でテストを流すと、1 件が失敗し続ける

## 確かめてほしい自動の決定 (覆すコストの高い順)
| 決定 | 項目 | 根拠 | 覆すコスト | 記録 |
|---|---|---|---|---|
| core/ADR-0039 を accepted にした: 項目が 0 件のときの表示を、ヘッダーとフッターの間に中身の一部として置く (core/ADR-0024・0025 の一部改訂) | no-item-placeholder-overlaps-tall-header | 委任状の「自動承認」と、委任状で認めた例外 | 高 | `kasane/decisions/core/0039-empty-displays-in-content-flow.md` |
| core/ADR-0040 を起票して accepted にした: 狭い中身は、ヘッダー・フッター・グループの見出し・画像の代わりの表示でも中央に置く | platform-placement-parity-check | 委任状の「自動承認」と、準備でのオーナーの決定 | 高 | `kasane/decisions/core/0040-center-narrow-content.md` |
| iOS のスクロールの命令は、余白・固定の見出し・収まらない高さの項目・先頭への命令だけ、ライブラリが自前で動きを進める。ほかは OS の動きのまま | platform-placement-parity-check | 「一方向で着地する」約束を保つ | 中 | archive の design.md Decision 1 |
| 画面に収まらない高さの項目へのスクロールは、両プラットフォームとも項目の先頭に合わせる | platform-placement-parity-check | 概念の文書の約束 | 中 | archive の design.md Decision 2 |
| 0 件の表示が収まるかの判定で、ヘッダーかフッターのある側は安全領域を覆っているものとして扱い、無い側は安全領域と `contentPadding` の大きいほうを境目にする | no-item-placeholder-overlaps-tall-header | 「間に置く」と「ヘッダーなしの見え方は変えない」の両立 | 中 | archive の proposal.md |

ほかに、覆すコストが低い決定が 34 件ある (`autopilot-log.md` の `[決定]` の行)。

- 自動承認した ADR: core/ADR-0039・core/ADR-0040 (どちらも footer に「オーナー未確認」の印がある)
- 自動照合した画面 (画像は `git show <SHA>:<パス>` で取り出せる):
  - android-sample-status-bar-contrast のライトとダーク: `01a88b9` の `kasane/changes/android-sample-status-bar-contrast/evidence/sample-list-{light,dark}-after.png`
  - no-item-placeholder-overlaps-tall-header の 4 状態 (両プラットフォーム): `64edf82` の `kasane/changes/no-item-placeholder-overlaps-tall-header/ui/verification/`
  - platform-placement-parity-check の 2 画面 (Android): `933967c` の `kasane/changes/platform-placement-parity-check/ui/verification/`
- README の画像 6 枚 (`assets/`): 撮り直した。写ってはいけないものが無いことは担当・レビュアー・メインが確かめた。採否を見てほしい。Android の 3 枚は、最後の状態の Sample とも画素で比べ、上端のアイコンの行以外は同じだった (iOS の 3 枚は比べていない)

## 次にやること
- 保留がある: 判断を委任状の「保留の判断」に書き、ksn-autopilot の継続の実行で続けるか、項目のブランチの exploration.md から ksn-explore で議論する
- 統合ブランチをレビューし、`develop` へマージする
- 項目を個別に取り消すなら: 統合ブランチで、実装のマージ (`git revert -m 1 <マージの SHA>`) と、その項目の蒸留のコミットの両方を revert する。iOS の 4 項目は同じファイルに順に積んであるため、後の項目から順に戻す
- 利用者向け Skill の追従 (`docs-refresh`)。取り込むと、次の記述が実際の動きと合わなくなる:
  - `kscollectionview-ios` の `basics.md`: 不正な入力の表 (二重登録・間隔・列数・`minItemWidth`) と、スクロールの節 (余白を見ないと書いてある)
  - 両プラットフォームの `paging.md`: 0 件の表示を画面の真ん中に重ねるとした記述
  - Android の、狭い中身と画像の代わりの表示の位置
  - `kscollectionview-ios` の `layout.md`: 誤りではないが、ヘッダーの高さの変化に追従することが書かれていない
- スクロール性能の体感ゲート (未判定。基準機での手動のフリックが要る):
  - iOS のヘッダーのある一覧をフリックする
  - 0 件の表示が出ている一覧をスクロールする (iOS は、この間だけスクロールのたびに表示の高さを測り直す)
  - 120Hz の iPhone で、余白のある一覧にアニメーションつきの `scrollTo` を出す。`CADisableMinimumFrameDurationOnPhone` を宣言していないアプリでは 60Hz になる
- 昇格待ちの教訓: `measure-the-reported-appearance-not-a-proxy` (3 回) → ksn-lesson の昇格モード
- 関連リポジトリへの起票の候補: KsAppKMP と色しらべの iOS にあるヘッダー / フッターの高さの回避策と、0 件の表示の自作は、この変更を含む版で外せる見込み (外せることは確かめていない)
- 見つけた問題 (起票していない) → 起票するなら ksn-explore の簡易起票で:
  - iOS: グループの見出しも、表示中に中身の高さが変わると枠が前の高さのまま残る (iOS 27.0・17.5 で再現)
  - iOS: 終端まで読み込んだ一覧で、末尾への追加と `contentPadding` の変更が同時に届くと、末尾の 76pt 手前で止まる。余白の変更が無くても 43pt 手前で止まるという報告もあるが、測定の記録が無く、再現の確認から要る
  - Android: 最小の幅に `Dp.Unspecified` を渡すと、リリースビルドでも落ちる見込み (一時的なテストで 1 回再現)
  - 0 件の一覧でのプラットフォーム差 2 つ (以前から): 末尾へのスクロールの命令 (iOS は動かず、Android はフッターまで送る) と、取り直しが 0 件のまま終わったときの位置 (iOS は先頭、Android は位置を保つ)
  - iOS 本体のテスト「2000件を全件走査しても同時生存セルを可視範囲と再利用プールに留める」が、4 系統を同時に流したときに 1 回落ちた。単独の 3 回と、その後の全件では落ちていない。原因は未確認
- iOS のスクロールの命令に残る制約 (概念の文書の「分かっている限界」): アニメーションの途中に、列数の変化や、多くの追加と行き先の遠い並べ替えが重なると、見えている行が動く。着地の位置は合う
- テストの合計時間が上限の 10 分に近づいている。iOS 本体のテストが 567 件から 642 件に増え、3 分 11 秒から 4 分前後になった。次に大きくテストを足す前に、減らし方か上限 (cross/ADR-0008) の見直しを考える
- 文書の分割の提案 (急がない): `ios/architecture/collection-engine.md`・`android/architecture/compose-wrapper.md`・`kasane/handbook/cross/user-docs-writing.md` が、目安の 10,000 字を超えている
- 今回の対象外にした起票 5 件: ios-prefetched-cell-content-refresh・ios-self-sizing-layout-loop・ios-release-build-concurrency-warnings (上限 6 件の外なので、次の起票消化の候補になる)、image-fetch-concurrency-priority・deferred-verification-backlog (起票消化に向かない)
- 片付け: 統合ブランチを取り込み、保留が片付いたら、ksn-autopilot に「起票消化の記録をアーカイブして」と頼む
