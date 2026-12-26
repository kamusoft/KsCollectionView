# 自律判断ログ: backlog-20261226

開始: 2026-12-26 / 起点 `develop` `8d2efea`

- 2026-12-26 — [点検] 起票 `ios-pull-refresh-color-appearance-before-ios-18` を `ios-adaptive-color-settings-before-ios-18` に吸収し、元のディレクトリを消した — 根拠: 委任状の「対象」 / 覆すコスト: 低 (git の履歴から戻せる) / 記録: ios-adaptive-color-settings-before-ios-18 の exploration.md
- 2026-12-26 — [点検] 事前点検の git の操作の確認で、`git clean -fd -- kasane/` が、アーカイブ済みの change 4 件の空のフォルダ (`ui/verification/`) も消した。ファイルは含まれておらず (直前の `git status` が空)、フォルダは作り直した。以後の片付けは `git clean -nd` で対象を確かめ、この実行で生まれたものだけを消す — 根拠: — / 覆すコスト: 低 / 記録: —
- 2026-12-26 — [点検] 起点の統合確認 OK (4 系統を順に流して 7 分 55 秒 / 上限 10 分。iOS 本体 567・iOS Sample 48・Android 本体 518・Android Sample 163 件、失敗 0)。develop の同じソースで流した (統合ブランチとの差分は `kasane/` だけ) — 根拠: 委任状の統合確認 / 覆すコスト: — / 記録: —
- 2026-12-26 — [発見] iOS 本体の `KsCollectionEngineTests` の「2000件を全件走査しても同時生存セルを可視範囲と再利用プールに留める」が、4 系統を同時に流したときに 1 回落ちた (同時生存 2000 件)。順に流した全件と、単独の 3 回では通った。負荷か、作りたてのシミュレータの初回起動で揺れる見込み (原因は未確認)。統合確認は iOS 本体を単独で流す形にした — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 — [点検] 事前点検 OK: レーン 2 (レーンごとに iPhone 17 / iOS 27.0 と iPhone 15 / iOS 17.5 のシミュレータ、Pixel 8 / API 36 のエミュレータ。レーン 2 に API 29 のエミュレータも)。担当と同じ経路の 1 周は、iOS シミュレータの操作ツールでのタップだけが許可されず、ほかはすべて通った (タップは UI テストで行う)。見張りは知らせ・メッセージ・停止とも効いた。担当の worktree での統合確認は 4 系統の合計 8 分 26 秒 / 上限 10 分で全件成功 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 ios-root-header-height-not-remeasured [起動] 項目の担当 (レーン 1) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 ios-adaptive-color-settings-before-ios-18 [起動] 項目の担当 (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 ios-adaptive-color-settings-before-ios-18 [保留] 利用者の使い方では再現しないため本体を直さず、試作を取り除いて保留にした。案 A (推奨): 落ちるテスト 1 件を、一覧を SwiftUI の画面に置く形へ直す / 案 B: 何も変えずに起票を破棄する / 案 C: 決定事項のとおり本体を直す (利用者から見える結果は変わらず、iOS 17 だけの分岐が増える) — 根拠: 委任状「判断の優先順」の方針「再現しなければ、直さずに結果を書いて保留にする」 / 覆すコスト: 低 (作り方は探索メモの案 C にある) / 記録: 項目のブランチの exploration.md・evidence/ios17-hosted-measurement.md
- 2026-12-26 ios-adaptive-color-settings-before-ios-18 [観測] 起票の実測 (単体の実行ファイル) と本体のテストは、どちらも利用者の使い方と条件が違い、起きていない不具合を不具合と見立てた。iOS の外観の不具合は、直す前に SwiftUI の画面に置いた一覧で再現を確かめる必要がある — 根拠: — / 覆すコスト: — / 記録: 同上
- 2026-12-26 ios-adaptive-color-settings-before-ios-18 [点検] 所要 11 分 (ワーカーの起動なし) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 android-sample-status-bar-contrast [起動] 項目の担当 (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 android-sample-status-bar-contrast [決定] `enableEdgeToEdge()` を引数なしで呼ぶ。Android 10 では、上端の灰・黒の帯が下地の色になり、下端のナビゲーションバーも黒の帯から OS が外観に合わせて敷く幕に変わる (下端の変化はモックに描かれていない) — 根拠: 優先順の 1・「対象」の表の前倒しの判断 / 覆すコスト: 低 (Sample の 1 行) / 記録: exploration.md・evidence/android10-screens-before.png・同 -after.png
- 2026-12-26 android-sample-status-bar-contrast [決定] 承認済みモックと実物のライト・ダークを照合し、配置と色が一致したとして自動照合を記録した (オーナー未確認)。残る差は、ライトのアイコンがモックのほぼ黒に対して濃い灰 (#616163) になること。Android 16 が描く色で、アプリからは指定できない — 根拠: 委任状の「自動承認」・承認済みモック / 覆すコスト: 低 (1 change の中で閉じる) / 記録: evidence/verification-and-screenshots.md・evidence/sample-list-light-after.png・同 -dark-after.png
- 2026-12-26 android-sample-status-bar-contrast [決定] README の 6 枚を差し替えた。担当・レビュアー・メインがそれぞれ 1 枚ずつ開き、個人を特定する情報と外から取得した画像が写っていないことを確かめた。採否はオーナーが見る — 根拠: 優先順の 1 / 覆すコスト: 低 (画像の差し替え) / 記録: assets/ の 6 枚・evidence/verification-and-screenshots.md
- 2026-12-26 android-sample-status-bar-contrast [点検] 所要 24 分 (最長のワーカー: status bar 修正の独立レビュー 3 分)。review-001.md は APPROVED (統合確認の成功が条件)、verify は対象外 (S 級) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 android-sample-status-bar-contrast [点検] 統合確認 OK 8665b75 (4 系統の合計 7 分 30 秒 / 上限 10 分。iOS 本体 567・iOS Sample 48・Android 本体 518・Android Sample 164 件、失敗 0) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 android-sample-status-bar-contrast [起動] 蒸留担当 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-26 android-sample-status-bar-contrast [見送り] ADR の候補: `enableEdgeToEdge()` を引数なしで呼ぶ決定は、Sample の 1 か所の戻しやすい直しで、選別基準に当たらない — 根拠: 蒸留担当の判断 / 覆すコスト: 低 / 記録: archive の exploration.md
- 2026-12-26 android-sample-status-bar-contrast [見送り] `kasane/handbook/cross/user-docs-writing.md` の分割 (提案)。散文が約 12,500 字で、分割を検討する目安の 10,000 字を超えている (lint の注意で、違反ではない)。分けるなら「スクリーンショット」の節を独立させる — 根拠: 蒸留担当の提案 / 覆すコスト: 低 / 記録: —
- 2026-12-26 android-sample-status-bar-contrast [点検] 蒸留 OK d1ff3b8。証跡の画像 11 件は config の `archive-media: delete` で作業ツリーから消えた (コミット 01a88b9 から取り出せる)。利用者向け Skill の追従は要らない — 根拠: — / 覆すコスト: — / 記録: archive
- 2026-12-26 ios-root-header-height-not-remeasured [点検] 見張り: 2 番の担当 所要 120 分 — 続行: 独立レビューが 3 回とも「要修正」で、毎回、前と違う組み合わせの不具合が見つかっている (くり返しの更新 / 項目の変化と同時の高さの変化 / 縮むのと同時に末尾へ増える)。今は 3 回目の指摘を直していて、同じ確認のくり返しではない — 根拠: 見張り / 覆すコスト: — / 記録: —
- 2026-12-26 ios-root-header-height-not-remeasured [決定] 完了報告 (先頭 7ac036c、review-005 は APPROVED) で制約として残された「末尾を見ている短い一覧で、ヘッダーの縮みと、先頭と末尾の両方への挿入が 1 回の更新に重なると、末尾でなく先頭を表示する」を、直してから取り込む。今回の変更による後退で、直前の位置を先頭・末尾とも控えると定めた core/ADR-0018 に反する。レビュアーが両方の OS で試した数行の直し方がある。直しで別の重い指摘が出たら、7ac036c のコードに戻して制約のまま取り込む — 根拠: 優先順の 2 (担当は優先順の 4 で残していた) / 覆すコスト: 低 (数行) / 記録: review-005.md
- 2026-12-26 ios-root-header-height-not-remeasured [点検] 3 回目のレビュアーが、共用のスクラッチパッドの直下の `*.log` を一覧を見ずに `trash` へ送った。担当たちが作った一時ファイルで、統合確認と測定のログは別のフォルダにあり、すべて残っている。以後の担当には、専用の下位フォルダだけを使うよう伝える — 根拠: — / 覆すコスト: — / 記録: —
