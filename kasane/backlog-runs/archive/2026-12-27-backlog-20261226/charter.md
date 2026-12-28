# 委任状: backlog-20261226

承認: 2026-12-26 オーナー

## 種類
起票消化

## 対象 (起票消化のみ)
前倒しの判断の全文は、各項目の exploration.md の「決定事項」にある。表はその要約。表の順に着手し、触る範囲が重なる項目は直列にする。

| 項目 (change-id) | 推定級 | 触る範囲の見当 | 前倒しの判断 | 承認済みモック |
|---|---|---|---|---|
| ios-root-header-height-not-remeasured | S | `ios/Sources/KsCollectionView/KsCollectionViewController.swift`・`KsHostingSupplementaryView.swift`、`ios/Tests/KsCollectionViewTests/` の新しいファイル | 高さが変わったときだけ、中身を外さずに枠を測り直す。ヘッダーが見えていれば行を下へ押し、画面の外なら見えている先頭の行を保つ。ルートのフッターも含める。切れていた中身が見えるようになる変化にモックは要らない | |
| ios-adaptive-color-settings-before-ios-18 | S | `ios/Sources/KsCollectionView/KsCollectionView.swift` と変換用の新しい内部ファイル、`ios/Tests/KsCollectionViewTests/` の色のテスト | `ios-pull-refresh-color-appearance-before-ios-18` を吸収する。iOS 17 で外観ごとに色を解決する。iOS 16 は直さず未確認と記録する。iOS 17.5 で本体のテストを 1 回全件流し、今の失敗 1 件が通ることを確かめる。本来の色に戻る変化にモックは要らない | |
| ios-invalid-input-handling-gaps | S | `ios/Sources/KsCollectionView/KsCollectionLayout.swift`・`KsLayoutMetrics.swift`・`KsTemplateRegistry.swift`・`KsCollectionViewController.swift` (レイアウトの検査)・`KsCollectionView+Reorder.swift` (コメント)、`ios/Tests/KsCollectionViewTests/` | 4 点とも、コードを core/ADR-0011 と Android に揃える。二重登録はデバッグビルドで停止する。停止の時点が、一覧に渡して表示するときへ移ることを受け入れる。有限でない間隔も検査する | |
| android-sample-status-bar-contrast | S | `samples/android/app/src/` の `MainActivity.kt`・テスト、`assets/*.png` 6 枚、`kasane/handbook/cross/user-docs-writing.md` | 画面を端まで広げる指定を明示し、アイコンの明暗を Sample の外観に合わせる。色は指定しない。直した後に README の 6 枚を、前回と同じ組の端末で撮り直す | `artifacts/android-sample-status-bar-contrast/` の `sample-list` (light・dark) |
| no-item-placeholder-overlaps-tall-header | M | `ios/Sources/KsCollectionView/KsCollectionViewController.swift`・`KsPagingPlaceholderView.swift`・`KsPagingFooterStack.swift`、`android/kscollectionview/src/` の `KsCollectionView.kt`・`KsPagingDisplay.kt`、両方のテスト | 0 件の表示を、ヘッダーとフッターの間に中身の一部として置く。公開 API は足さない。core/ADR-0024・0025 の一部改訂 (core/ADR-0039) を認める。`ios-root-header-height-not-remeasured` が `完了` してから着手する。保留になったら、この項目も保留にする | `artifacts/no-item-placeholder-overlaps-tall-header/` の `empty-list` (no-header・short-header・tall-header・tall-header-scrolled)。両プラットフォーム共通 |
| platform-placement-parity-check | M | `ios/Sources/KsCollectionView/KsCollectionViewController.swift` (スクロールの命令)、`android/kscollectionview/src/` の `KsCollectionView.kt`・`KsPagingDisplay.kt`・`KsImage.kt`、両方のテスト | 3 点とも揃える。スクロールは iOS を余白の内側に、狭いヘッダー・フッター・グループの見出しと画像の代わりの表示は Android を中央に。Android の見た目が変わることを受け入れる | `artifacts/platform-placement-parity-check/` の `narrow-header` (normal)・`image-slot` (loading-and-failure)。Android |

モックの置き場は `kasane/backlog-runs/backlog-20261226/` からの相対。画面の文言は架空の例で、正とするのは配置と色。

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
- 公開 API を足さない。足さないと直せないと分かったら、その項目を保留にする
- 利用者向け Skill (`skills/`) は書き換えない。追従が要る点は報告に書く
- 実行時の不具合は、修正前の再現と修正後の解消を同じ手順で確かめる (`kasane/handbook/cross/runtime-behavior-verification.md`)。下調べの見立ては、どれも動かして確かめたものではない。再現しなければ、直さずに結果を書いて保留にする

## 任せない判断
- ゴール / 非ゴール・前提の変更
- 取り消せない操作 (データの削除・本番環境への適用・外部への公開や送信・課金)
- 秘密情報 (認証情報・鍵・トークン) の作成と入力
- 公開 API・データ形式の破壊的変更
- accepted の ADR の改訂 (supersede・amends)。例外は core/ADR-0039 による core/ADR-0024・0025 の一部改訂だけで、オーナーが 2026-12-26 に決めた
- 関連リポジトリ (`relations` の相手) と、KsAppKMP・色しらべなど利用側のアプリへの書き込み
- 1 変更に収まらない・進行中のロードマップのゴールと重なる (ロードマップの議論が要る)
- 正解を結果を見ながら決める調整型 (ksn-live の領分)

## 自動承認
蒸留での ADR の accepted 化と、UI の最終承認 (自動照合) の記録を、ksn-autopilot の担当が行うことを許可する。権限の判定に拒否されたものは承認待ちとして残し、報告の後にオーナーが承認する。

## 検証手段と端末
| 用途 | 端末の種類 | 台数 | 使うフェーズ |
|---|---|---|---|
| iOS のテスト・画像の撮影 | iPhone 17 / iOS 27.0 のシミュレータ | 4 (レーンごとに 1、メインの統合確認に 2) | すべて |
| 古い iOS での確認 | iPhone 15 / iOS 17.5 のシミュレータ | 2 (レーンごとに 1) | ios-adaptive-color-settings-before-ios-18 (全件)、iOS の項目 (関わるテストだけ) |
| Android の画像の撮影・照合 | Pixel 8 定義 / Android 16 (API 36) のエミュレータ | 2 (レーンごとに 1) | android-sample-status-bar-contrast・no-item-placeholder-overlaps-tall-header・platform-placement-parity-check |
| 古い Android での確認 | Android 10 (API 29) のエミュレータ | 1 | android-sample-status-bar-contrast |

端末はこの実行のために新しく作り、既存の端末は使わない。実機は使わない。`adb` と Gradle の端末の操作には、必ず宛先の端末を指定する (実機がつながっているため)。

統合確認: ビルドはテストのコマンドが兼ねる / テストは次の 4 系統を全件流し、実行件数も確かめる / 所要時間の上限: 10 分 (4 系統それぞれの時間の合計。cross/ADR-0008。2026-12-26 に順に流した実測は 7 分 55 秒)
1. `ios/` で `xcodebuild test -scheme KsCollectionView -destination 'platform=iOS Simulator,name=<レーンの端末>,OS=27.0' -configuration Debug -collect-test-diagnostics never`
2. `samples/ios/` で `xcodebuild test -project KsCollectionViewSamples.xcodeproj -scheme KsCollectionViewSamples -destination 'platform=iOS Simulator,name=<レーンの端末>,OS=27.0' -collect-test-diagnostics never`
3. `android/` で `./gradlew :kscollectionview:testDebugUnitTest --rerun-tasks`
4. `samples/android/` で `./gradlew :app:testDebugUnitTest --rerun-tasks`

待ち時間を減らすため、独立した 3 組 (1 / 2 / 3 の後に 4) は同時に流してよい。1 と 2 を同時に流すときは、別の端末を使う。同時に流して合計が上限を超えたら、4 系統を順に流して測り直した値で判定する。

あわせて `python3 scripts/local-path-lint.py`・`scripts/identity-lint.py`・`scripts/comment-policy-lint.py`・`scripts/ci/run-tests.py`・`scripts/ci/check-readme-examples.py .` が通る (時間の上限には数えない)。

iOS 17.5 では、`ios-adaptive-color-settings-before-ios-18` が入るまで `KsLoadingIndicatorColorTests` の 1 件が失敗する (既知)。

worktree の準備: `なし` (`ANDROID_HOME` が設定済みのため `local.properties` は要らない)

## 予算
- ksn-conductor の起動回数の上限 (1 回の実行あたり): 18
- 並列数: 2
- 止める条件: 同じ担当 (同じ起動) の停止報告が、同じ論点・同じ Requirement で 2 回続いたら、その項目を保留にする / 統合確認で同じテストが 2 回続けて落ちたら、全体を止める

## 禁止事項
- `main`・`develop` への取り込みと push、Pull Request の作成、リリースに関わる操作 (`.github/workflows/release.yml`・`scripts/release/`・配信用リポジトリ)
- 新しい依存の追加
- 既存のシミュレータ・エミュレータ・実機の操作
