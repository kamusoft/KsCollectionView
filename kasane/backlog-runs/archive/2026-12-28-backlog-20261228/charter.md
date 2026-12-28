# 委任状: backlog-20261228

承認: 2026-12-28 オーナー

## 種類
起票消化

## 対象 (起票消化のみ)
1 番目は KsAppKMP から起票されたもの (オーナーが優先と指定した)。前倒しの判断は、すべて 2026-12-28 にオーナーが推奨どおりと答えたもの。

| 項目 (change-id) | 推定級 | 触る範囲の見当 | 前倒しの判断 | 承認済みモック |
|---|---|---|---|---|
| short-list-append-jumps-to-end | M | `ios/Sources/KsCollectionView/KsCollectionViewController.swift` (`edgeToKeep` と呼び出し)・場合により `KsCompositionalLayout.swift`、`android/kscollectionview/src/` の `KsPositionKeeper.kt` (`keepEdge`)、両方のテスト、`kasane/decisions/core/`・`kasane/concepts/` | 既定の動きを両 OS で直し、公開 API は足さない。差し替えの直前に先頭と末尾の両方を表示していて、末尾にだけ項目が入ったときは、足した分が 1 画面に収まるときだけ末尾に留め、収まらなければ先頭のままにする。ページングの終端の後にも当てはめる。両端に同時に入ったときは、今と同じく先頭を優先する。1 画面を超える追加と、1 画面より高い 1 件で先頭に残ることを受け入れ、`scrollToEnd` で末尾を見せられることを概念の文書に書く。core/ADR-0018 を一部改訂する ADR を 1 件足す。Android で、フッターだけを付けた一覧が 0 件から読み込まれると末尾に着く疑いは、テストで確かめ、起きるなら一緒に直す | |
| ios-pinned-header-jitters-on-append | S | `ios/Sources/KsCollectionView/KsCompositionalLayout.swift`・`KsCollectionViewController.swift` (`settleContentBottomIfKept()`)、`ios/Tests/KsCollectionViewTests/KsEdgeInsertionTests.swift` | 録画と毎フレームの位置で再現したら直す。画面で再現しなければ、直さずに保留にする。完了の線は、同じグループの見出しが固定され続ける追加で、ずれが 1pt 以内 (iOS 27.0・17.5)。押し上げの途中・グループの交代・500 件を超えるグループは、今より悪くしない。直り切らなければ「分かっている限界」に書いて完了にしてよい。末尾に留める 1 つの動きは崩さない | |
| ios-rows-overlap-on-append-with-padding-change | S | `ios/Sources/KsCollectionView/KsCollectionViewController.swift` (`update(configuration:)`・`apply`・`settleContentBottomIfKept()`)、`ios/Tests/KsCollectionViewTests/KsEdgeInsertionTests.swift` | 入力欄つきのチャットの形の仮の画面で再現したら直す。再現しなければ、直さずに保留にする。追加のアニメーションを保ったまま直す。動きを省く形にしないと直せないなら、保留にする。行間を狭める更新での重なりも一緒に直す。固定中の見出しのずれは、この変更の後に測り直し、前の項目の線を保つ | |
| ios-prefetched-cell-content-refresh | S | `ios/Sources/KsCollectionView/KsCollectionViewController.swift` (`applyContent`・`reconfigureVisibleCells`・`willDisplay`)・`KsHostingCell.swift`、`ios/Tests/KsCollectionViewTests/`、`kasane/concepts/ios/architecture/collection-engine.md` | シミュレータで「親の状態だけを変えてから、ゆっくり送る」操作を先に試す。古い中身が画面に出たら、画面に入るときに、古い状態で作られた行だけを作り直す。再現しなければ、動きを変えるコードは足さず、実際と違うコメント 2 か所と概念の文書だけを直して完了にする | |
| ios-release-build-concurrency-warnings | S | `ios/Sources/KsCollectionView/KsCollectionViewController+Reorder.swift`・`KsCollectionViewController.swift` (適用の時点の処理)・`KsReorderDrag.swift` | 警告 2 件を直すだけにする。最初に警告の全文を記録し、利用者役のリリースビルドで 0 件になることを確かめる。CI の検査は足さない | |
| ios-self-sizing-layout-loop | S | `ios/Tests/KsCollectionViewTests/KsCollectionEngineTests.swift`。直すなら `ios/Sources/KsCollectionView/KsHostingCell.swift` など | 記録の条件 (iPhone 16e・iOS 26.0) と iOS 27.0 で、今も起きるかを確かめる。起きなければ、条件と結果を書いて完了にする。起きたら原因を特定し、S に収まるときだけ直す。大きな直しが要るなら、条件と原因を書いて保留にする。KsAppKMP の「配置の計算が終わらない」件が起きなくなったことを、直った根拠にしない | |

着手の順: レーン 1 は表の上から 5 番目までを直列に進める (どれも `KsCollectionViewController.swift` に触れるため)。レーン 2 は `ios-self-sizing-layout-loop`。`KsHostingCell.swift` が重なるため、`ios-prefetched-cell-content-refresh` は、`ios-self-sizing-layout-loop` が `完了` か `保留` になってから着手する。

## 完了条件
| # | 条件 | 確かめ方 |
|---|---|---|
| 1 | 対象の各項目の状態表の行が `完了` か `保留` | `autopilot-state.md` |
| 2 | 統合確認のビルドとテストが統合ブランチの先頭で通り、所要時間の上限に収まる | 下の「検証手段と端末」の統合確認のコマンド |

## 判断の優先順
1. この委任状に書いた方針 (「対象」の表の前倒しの判断を含む) と、exploration.md の決定事項のうち「自律決定」の印の無いもの
2. accepted の ADR・handbook の規約・concepts の記述
3. (使わない)
4. 元に戻しやすく、触るファイルが少ない案
5. 1〜4 で案が並んだら ksn-advise の助言を材料に決める

このプロジェクトの方針:
- スクロール性能の体感ゲート (`kasane/handbook/cross/scroll-performance-gate.md`) に当たる変更では、合否を付けずに「未判定」と記録し、理由と確かめ方を `[申し送り]` で報告して先へ進む。項目は保留にしない。オーナーが報告の後にまとめて確かめる
- 足すテストは、確かめる条件を絞り、固定の待ち時間を使わない。テスト 4 系統の合計が上限に近い (2026-12-27 の実測 8 分 12 秒〜8 分 42 秒) ため、テストを足した項目は、足した時間を報告に書く
- iOS の本体のコードを変える項目は、完了の前に iOS 17.5 でも本体のテストを全件流す。前回の終わりには 660 件すべて成功した
- `./gradlew --stop` を使わない (ほかの作業のデーモンまで止まる)
- 公開 API を足さない。足さないと直せないと分かったら、その項目を保留にする
- 利用者向け Skill (`skills/`) は書き換えない。追従が要る点は報告に書く
- 実行時の不具合は、修正前の再現と修正後の解消を同じ手順で確かめる (`kasane/handbook/cross/runtime-behavior-verification.md`)。下調べの見立ては、どれも動かして確かめたものではない。再現しなかったときの扱いは、「対象」の表に従う
- 見つけた問題は、どの画面のどんな操作で起きるかを言えるものだけを「スコープ外の発見」に書く。まれな条件の重なりや数 pt のずれは、概念の文書の「分かっている限界」に残すだけにする

## 任せない判断
- ゴール / 非ゴール・前提の変更
- 取り消せない操作 (データの削除・本番環境への適用・外部への公開や送信・課金)
- 秘密情報 (認証情報・鍵・トークン) の作成と入力
- 公開 API・データ形式の破壊的変更
- accepted の ADR の改訂 (supersede・amends)。例外は、short-list-append-jumps-to-end で core/ADR-0018 を一部改訂し、先頭と末尾の両方を表示しているときの扱いを決めることだけで、オーナーが 2026-12-28 に決めた
- 関連リポジトリ (`relations` の相手) と、KsAppKMP・色しらべなど利用側のアプリへの書き込み
- 1 変更に収まらない・進行中のロードマップのゴールと重なる (ロードマップの議論が要る)
- 正解を結果を見ながら決める調整型 (ksn-live の領分)

## 自動承認
蒸留での ADR の accepted 化と、UI の最終承認 (自動照合) の記録を、ksn-autopilot の担当が行うことを許可する。権限の判定に拒否されたものは承認待ちとして残し、報告の後にオーナーが承認する。

## 検証手段と端末
| 用途 | 端末の種類 | 台数 | 使うフェーズ |
|---|---|---|---|
| iOS のテスト・録画 | iPhone 17 / iOS 27.0 のシミュレータ | 4 (レーンごとに 1、メインの統合確認に 2) | すべて |
| 古い iOS での確認 | iPhone 15 / iOS 17.5 のシミュレータ | 2 (レーンごとに 1) | iOS の本体のコードを変える項目 |
| 記録の条件での再現 | iPhone 16e / iOS 26.0 のシミュレータ | 1 (レーン 2) | ios-self-sizing-layout-loop |
| 短い一覧への追加の動きの確認 | Pixel 8 定義 / Android 16 (API 36) のエミュレータ | 1 (レーン 1) | short-list-append-jumps-to-end |

端末はこの実行のために新しく作り、既存の端末は使わない。記録をアーカイブするときに消す。実機は使わない。`adb` と Gradle の端末の操作には、必ず宛先の端末を指定する。

統合確認: ビルドはテストのコマンドが兼ねる / テストは次の 4 系統を全件流し、実行件数も確かめる / 所要時間の上限: 10 分 (4 系統それぞれの時間の合計。cross/ADR-0008)
1. `ios/` で `xcodebuild test -scheme KsCollectionView -destination 'platform=iOS Simulator,name=<レーンの端末>,OS=27.0' -configuration Debug -collect-test-diagnostics never`
2. `samples/ios/` で `xcodebuild test -project KsCollectionViewSamples.xcodeproj -scheme KsCollectionViewSamples -destination 'platform=iOS Simulator,name=<レーンの端末>,OS=27.0' -collect-test-diagnostics never`
3. `android/` で `./gradlew :kscollectionview:testDebugUnitTest --rerun-tasks`
4. `samples/android/` で `./gradlew :app:testDebugUnitTest --rerun-tasks`

待ち時間を減らすため、1 を単独で流した後に、2 と「3 の後に 4」を同時に流す。合計が上限を超えたら、4 系統を順に流して測り直した値で判定する。

あわせて `python3 scripts/local-path-lint.py`・`scripts/identity-lint.py`・`scripts/comment-policy-lint.py`・`scripts/ci/run-tests.py`・`scripts/ci/check-readme-examples.py .` が通る (時間の上限には数えない)。

worktree の準備: `なし` (`ANDROID_HOME` が設定済みのため `local.properties` は要らない)

## 予算
- ksn-conductor の起動回数の上限 (1 回の実行あたり): 18
- 並列数: 2
- 止める条件: 同じ担当 (同じ起動) の停止報告が、同じ論点・同じ Requirement で 2 回続いたら、その項目を保留にする / 統合確認で同じテストが 2 回続けて落ちたら、全体を止める

## 禁止事項
- `main`・`develop` への取り込みと push、Pull Request の作成、リリースに関わる操作 (`.github/workflows/release.yml`・`scripts/release/`・配信用リポジトリ)
- 新しい依存の追加
- 既存のシミュレータ・エミュレータ・実機の操作
