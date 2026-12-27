# 委任状: backlog-20261227

承認: 2026-12-27 オーナー

## 種類
起票消化

## 対象 (起票消化のみ)
前倒しの判断の全文は、各項目の exploration.md の「決定事項」にある。表はその要約。

| 項目 (change-id) | 推定級 | 触る範囲の見当 | 前倒しの判断 | 承認済みモック |
|---|---|---|---|---|
| ios-append-stops-short-of-end | S | `ios/Sources/KsCollectionView/KsCollectionViewController.swift` (更新の適用と位置の処理)・場合により `KsCompositionalLayout.swift`、`ios/Tests/KsCollectionViewTests/` の `KsEdgeInsertionTests.swift` か `KsPagingPositionTests.swift` | 末尾に留める差し替えでは、同じ更新の中で、フッターと行の高さが決まった後の末尾に合わせる。差分の適用が終わってから跳ばす 2 段の動きにはしない (core/ADR-0018)。行の高さが不揃いな一覧 (例 43pt) は、先に再現を確かめ、再現したら同じ変更で直す。直しが端の処理を大きく複雑にするなら、フッターの分だけ直し、残りを「分かっている限界」に書いて完了にしてよい | |
| ios-group-header-height-not-remeasured | M | `ios/Sources/KsCollectionView/KsCollectionViewController.swift`・`KsCompositionalLayout.swift`・`KsRootSupplementaryPlacement.swift`、`ios/Tests/KsCollectionViewTests/` の新しいファイル | 見えているグループの見出しの中身の高さが変わったら、枠を測り直す。内側の状態だけの変化も含める。固定中も含めて、見出しのすぐ下の行が、すぐ下に残るように行を動かす。画面の上に出た固定しない見出しでは、見えている行の位置を保つ。`ios-append-stops-short-of-end` が `完了` か `保留` になってから着手する。1 グループが内部で分割される場合 (500 件を超えるグループ) が収まらなければ、分割されないグループだけ直し、残りを「分かっている限界」に書いて完了にしてよい。切れていた中身が見えるようになる変化にモックは要らない | |
| android-unspecified-min-item-width-crash | S | `android/kscollectionview/src/` の `KsLayout.kt`・`KsCollectionView.kt`・`KsPrefetchDeclaration.kt` とテスト | `minItemWidth` の `Dp.Unspecified` を、リリースビルドでは警告を出して 1dp として扱う。行間・列間・グループの間隔・見出しの下の間隔に有限でない値を渡したときも不正な入力とし、デバッグビルドで停止、リリースビルドで警告を出して 0 として扱う (iOS と同じ)。今は 0 として動いている `Dp.Unspecified` の間隔が、デバッグビルドで停止するようになることを受け入れる。`minItemWidth` の無限大は 1 列のまま、`contentPadding` は対象外 | |
| empty-list-scroll-behavior-parity | S | `android/kscollectionview/src/` の `KsPositionKeeper.kt`・場合により `KsCollectionView.kt` とテスト | 0 件のまま取り直しが終わったら、Android も先頭を表示する (iOS に揃える。失敗で終わったときも同じ)。末尾へのスクロールの命令の差は残し、コードを変えない。項目があった一覧が取り直しで 0 件になったときの位置は対象外で、気づいたことだけ報告する。`android-unspecified-min-item-width-crash` と同じファイルに触れるときは直列にする | |
| ios-live-cell-count-test-flaky | S | `ios/Tests/KsCollectionViewTests/KsCollectionEngineTests.swift` だけ | テストの待ち方を規約に合わせる。期限切れは、その場で実測値つきで失敗させて走査を打ち切り、失敗の文に、段・アプリの状態・見えている数・表示位置を載せる。上限 (見えている数の 4 倍) は緩めない。再現しなくても、次に落ちたときに原因が読める形になっていれば完了にする。製品の側の問題と分かったら、直さずに保留にする | |

着手の順: レーン 1 は `ios-append-stops-short-of-end` → `ios-group-header-height-not-remeasured`。レーン 2 は `android-unspecified-min-item-width-crash` → `empty-list-scroll-behavior-parity` → `ios-live-cell-count-test-flaky`。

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
- 足すテストは、確かめる条件を絞り、固定の待ち時間を使わない。テスト 4 系統の合計が上限に近い (2026-12-27 の実測 8 分 41 秒) ため、テストを足した項目は、足した時間を報告に書く
- iOS の本体のコードを変える 2 項目は、完了の前に iOS 17.5 でも本体のテストを全件流す。起点では 642 件すべて成功する (既知の失敗は無い)
- `./gradlew --stop` を使わない (ほかの作業のデーモンまで止まる)
- 公開 API を足さない。足さないと直せないと分かったら、その項目を保留にする
- 利用者向け Skill (`skills/`) は書き換えない。追従が要る点は報告に書く
- 実行時の不具合は、修正前の再現と修正後の解消を同じ手順で確かめる (`kasane/handbook/cross/runtime-behavior-verification.md`)。下調べの見立ては、どれも動かして確かめたものではない。再現しなければ、直さずに結果を書いて保留にする

## 任せない判断
- ゴール / 非ゴール・前提の変更
- 取り消せない操作 (データの削除・本番環境への適用・外部への公開や送信・課金)
- 秘密情報 (認証情報・鍵・トークン) の作成と入力
- 公開 API・データ形式の破壊的変更
- accepted の ADR の改訂 (supersede・amends)。例外は無い
- 関連リポジトリ (`relations` の相手) と、KsAppKMP・色しらべなど利用側のアプリへの書き込み
- 1 変更に収まらない・進行中のロードマップのゴールと重なる (ロードマップの議論が要る)
- 正解を結果を見ながら決める調整型 (ksn-live の領分)

## 自動承認
蒸留での ADR の accepted 化と、UI の最終承認 (自動照合) の記録を、ksn-autopilot の担当が行うことを許可する。権限の判定に拒否されたものは承認待ちとして残し、報告の後にオーナーが承認する。

## 検証手段と端末
| 用途 | 端末の種類 | 台数 | 使うフェーズ |
|---|---|---|---|
| iOS のテスト | iPhone 17 / iOS 27.0 のシミュレータ | 4 (レーンごとに 1、メインの統合確認に 2) | iOS の 3 項目・統合確認 |
| 古い iOS での確認 | iPhone 15 / iOS 17.5 のシミュレータ | 1 (レーン 1) | ios-append-stops-short-of-end・ios-group-header-height-not-remeasured |
| 取り直しの後の位置の確認 | Pixel 8 定義 / Android 16 (API 36) のエミュレータ | 1 (レーン 2) | empty-list-scroll-behavior-parity |

端末はこの実行のために新しく作り、既存の端末は使わない。実機は使わない。`adb` と Gradle の端末の操作には、必ず宛先の端末を指定する (実機がつながっているため)。

統合確認: ビルドはテストのコマンドが兼ねる / テストは次の 4 系統を全件流し、実行件数も確かめる / 所要時間の上限: 10 分 (4 系統それぞれの時間の合計。cross/ADR-0008。2026-12-27 の実測は 8 分 41 秒)
1. `ios/` で `xcodebuild test -scheme KsCollectionView -destination 'platform=iOS Simulator,name=<レーンの端末>,OS=27.0' -configuration Debug -collect-test-diagnostics never`
2. `samples/ios/` で `xcodebuild test -project KsCollectionViewSamples.xcodeproj -scheme KsCollectionViewSamples -destination 'platform=iOS Simulator,name=<レーンの端末>,OS=27.0' -collect-test-diagnostics never`
3. `android/` で `./gradlew :kscollectionview:testDebugUnitTest --rerun-tasks`
4. `samples/android/` で `./gradlew :app:testDebugUnitTest --rerun-tasks`

待ち時間を減らすため、1 を単独で流した後に、2 と「3 の後に 4」を同時に流す。1 をほかの系統と同時に流すと、負荷で落ちるテストがある (`ios-live-cell-count-test-flaky`)。合計が上限を超えたら、4 系統を順に流して測り直した値で判定する。

あわせて `python3 scripts/local-path-lint.py`・`scripts/identity-lint.py`・`scripts/comment-policy-lint.py`・`scripts/ci/run-tests.py`・`scripts/ci/check-readme-examples.py .` が通る (時間の上限には数えない)。

worktree の準備: `なし` (`ANDROID_HOME` が設定済みのため `local.properties` は要らない)

## 予算
- ksn-conductor の起動回数の上限 (1 回の実行あたり): 15
- 並列数: 2
- 止める条件: 同じ担当 (同じ起動) の停止報告が、同じ論点・同じ Requirement で 2 回続いたら、その項目を保留にする / 統合確認で同じテストが 2 回続けて落ちたら、全体を止める

## 禁止事項
- `main`・`develop` への取り込みと push、Pull Request の作成、リリースに関わる操作 (`.github/workflows/release.yml`・`scripts/release/`・配信用リポジトリ)
- 新しい依存の追加
- 既存のシミュレータ・エミュレータ・実機の操作
