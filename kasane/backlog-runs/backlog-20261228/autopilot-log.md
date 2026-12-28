# 自律判断ログ: backlog-20261228

開始: 2026-12-28 / 起点: `develop` `f3204c6` / 統合ブランチ: `autopilot/backlog-20261228`

- 2026-12-28 — [点検] 起点の統合確認 OK (4 系統の合計 8 分 6 秒 / 上限 10 分。iOS 本体 660・iOS Sample 48・Android 本体 552・Android Sample 164 件、失敗 0)。1 回目は 10 分 11 秒で、iOS 本体 1 件と iOS Sample 1 件が落ちた。同じ機械で別のリポジトリの自動実行と端末の起動が重なり、負荷平均が 500 を超えていた。負荷が下がるのを待ち、4 系統を順に流した値で判定した — 根拠: 委任状の統合確認 / 覆すコスト: — / 記録: —
- 2026-12-28 — [点検] 事前点検 OK: レーン 2 (レーンごとに iPhone 17 / iOS 27.0 と iPhone 15 / iOS 17.5、レーン 1 に Pixel 8 / API 36 のエミュレータ、レーン 2 に iPhone 16e / iOS 26.0)。担当と同じ条件の確認は、拒否・許可待ちなしですべて通った。見張りは通知・メッセージ・停止とも効いた — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 short-list-append-jumps-to-end [起動] 項目の担当 (レーン 1) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [起動] 項目の担当 (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [申し送り] 完了報告に独立レビューが無いため差し戻す: 差分は記録だけだが、独立レビューを 1 回通し、review-001.md を付けて報告し直す — 根拠: 完了の確認 (review-NNN.md の APPROVED) / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [決定] 本体のコードを変えずに完了にする。iOS 26.0・27.0 のどちらでも起きず、原因 (安全領域が行の高さに入ること) は 2026-09-26 の変更で解消していた — 根拠: 優先順の 1・「対象」の行の「起きなければ、条件と結果を書いて完了にする」 / 覆すコスト: 低 (記録とテストだけの変更) / 記録: exploration.md の決定事項
- 2026-12-28 ios-self-sizing-layout-loop [決定] 新しいテストは足さず、`KsSafeAreaTests` の既存の 1 件に下端の行の高さの表明を足す — 根拠: 優先順の 4・review-001 の推奨 / 覆すコスト: 低 (表明 1 つ) / 記録: exploration.md の決定事項
- 2026-12-28 ios-self-sizing-layout-loop [観測] 当時のコードを今の環境で動かし、直しの 1 点だけを足し引きする比べ方で、起票の見立てと違う原因が決まった — 根拠: 担当の報告 / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [観測] 既存のテストを守りと呼ぶ前に、直しの部分ごと (上端・下端) に外して落ちるかを確かめる。上下をまとめて外したため下端の抜けに気づけず、独立レビューで見つかった — 根拠: 担当の報告 / 覆すコスト: — / 記録: review-001.md
- 2026-12-28 ios-self-sizing-layout-loop [点検] 所要 18 分 (最長のワーカー: 独立レビュー 2 分)。review-002.md は APPROVED (001 の Minor 2・Suggestion 2 はすべて反映)、verify は対象外 (S 級)。テストの件数は増えていない。記録の iOS 26.0.1 はこの機械に無く 26.0 で確かめた。実機と手のスクロールは確かめていない — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [点検] 統合確認の 1 回目 (4 系統の合計 8 分 37 秒) で、iOS 本体の `KsScrollCommandTests` の「アニメーションつきの命令は一方向に動いて余白の内側に着地する」1 件が落ちた (動きの途中の位置を拾えた数が 5 で、6 以上が要る)。ほかの 3 系統は全件成功。変更はテストの表明 1 つと記録だけで、このテストの対象に触れていない。別のリポジトリの自動実行のビルドが重なっていたため、担当に戻さず、負荷を待って iOS 本体の全件を流し直す — 根拠: 委任状の統合確認 / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [点検] 統合確認 OK 9120307 (4 系統の合計 8 分 27 秒 / 上限 10 分。1 回目は iOS 本体 1 件が落ち、負荷を待って全件を流し直して 660 件すべて成功。iOS Sample 48・Android 本体 552・Android Sample 164 件、失敗 0) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [起動] 蒸留担当 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [見送り] 今のコードから上書きを外しても落ちない (高さは揺れる) 理由は分かっていないため、長命の文書には書かず、archive の exploration.md に残した — 根拠: 蒸留担当の判断 / 覆すコスト: 低 / 記録: archive の exploration.md
- 2026-12-28 ios-self-sizing-layout-loop [見送り] `kasane/concepts/ios/architecture/collection-engine.md` の分割 (提案)。散文が約 20,600 字で、分割を検討する目安の 10,000 字を超えている (この変更より前から) — 根拠: 蒸留担当の提案 / 覆すコスト: 低 / 記録: —
- 2026-12-28 ios-self-sizing-layout-loop [観測] 昇格待ちの教訓: `fix-motion-defects-with-numeric-ab-on-device` (5 回)・`measure-the-reported-appearance-not-a-proxy` (4 回)。どちらもこの変更の前から — 根拠: 蒸留担当の報告 / 覆すコスト: — / 記録: kasane/lessons/inbox
- 2026-12-28 ios-self-sizing-layout-loop [点検] 蒸留 OK c9bd6fb。概念の文書 1 枚を更新、ADR は無し — 根拠: — / 覆すコスト: — / 記録: archive
- 2026-12-28 short-list-append-jumps-to-end [決定] 足した分の高さは、足した行のうち見える分の実際の高さで決め、画面の外は平均で数える — 根拠: 優先順の 1 (「対象」の行の「1 画面より高い 1 件で先頭に残る」) / 覆すコスト: 低 (両 OS の判定の関数の中で閉じる) / 記録: exploration.md の決定事項
- 2026-12-28 short-list-append-jumps-to-end [決定] 「1 画面」は一覧の枠の高さとし、フッターと余白は引かない — 根拠: 優先順の 4 / 覆すコスト: 低 (比べる値だけ) / 記録: exploration.md・spec
- 2026-12-28 short-list-append-jumps-to-end [決定] iOS で列数が同時に変わる差し替えは対象にせず、今の動きのままにする — 根拠: 優先順の 4 / 覆すコスト: 低 / 記録: proposal.md の Non-Goals・spec
- 2026-12-28 short-list-append-jumps-to-end [決定] 既存のテスト 1 件の期待を、決定した動きに直した (`KsRootSupplementaryHeightTests` の、全体が見えている 16 行に 44 行を足す場合)。下調べの「固定したテストは無い」は当たっていなかった — 根拠: 優先順の 1 / 覆すコスト: 低 (テストだけ) / 記録: exploration.md
- 2026-12-28 short-list-append-jumps-to-end [決定] レビューの上限の 3 周の後に、直し方の決まった 1 件 (iOS で画面の外の高い見出しを低く数える) を直して 4 周目に出した — 根拠: 優先順の 1 / 覆すコスト: 低 / 記録: deviation.md
- 2026-12-28 short-list-append-jumps-to-end [決定] Android では、足したグループとの境目の間隔 1 つ分を数えない — 根拠: 優先順の 4 / 覆すコスト: 低 / 記録: deviation.md
- 2026-12-28 short-list-append-jumps-to-end [決定] 相方の 4 周目の Major 1 件 (足した見出しが 1 つも見えないとき、iOS が前からある見出しの高さで数える) は降格し、直していない。例は見出しの高さが 20 倍違う一覧 — 根拠: 優先順の 4 / 覆すコスト: 低 / 記録: second-opinion-code-004.md
- 2026-12-28 short-list-append-jumps-to-end [発見] 短い一覧 [A, B] が [A, 新しい 50 件, B, 新しい 2 件] になる差し替えでは、両 OS とも今も末尾へ移る (`KsCollectionViewController.swift` の `appendedItemsFitViewport`、`KsPositionKeeper.kt` の `fitsAppended`)。手元の数件に、届いたデータが並び順で混ざる画面で起きる。決定は「末尾にだけ入ったとき」なので直していない。レビュアーが両 OS の一時的なテストで確かめた (1 周目のコード) — 根拠: — / 覆すコスト: — / 記録: deviation.md
- 2026-12-28 short-list-append-jumps-to-end [観測] 高さの見積もりの式で、レビューの指摘が 3 周続いた。初めから実際の行と見出しの単位で数える式と、高さがそろわない条件のテストを用意していれば減らせた — 根拠: 担当の報告 / 覆すコスト: — / 記録: review-001〜003.md
- 2026-12-28 short-list-append-jumps-to-end [観測] 提案の修正と実装を同じコミットに入れたため、verify が順序を履歴から確かめられなかった — 根拠: 担当の報告 / 覆すコスト: — / 記録: —
- 2026-12-28 short-list-append-jumps-to-end [申し送り] 利用者向け Skill の追従が要る: `kscollectionview-ios`・`kscollectionview-android` (ja・en) の、端への追加の説明 (`paging.md` の「終端」の行、ios の `basics.md` の差し替えの説明など) — 根拠: 担当の報告 / 覆すコスト: — / 記録: —
- 2026-12-28 short-list-append-jumps-to-end [点検] 所要 70 分 (最長のワーカー: 独立レビュー 7 分)。review-004.md は APPROVED、verify-004.md は VALID、相方のレビューは提案 1 回・コード 4 回。iOS 17.5 でも本体の 666 件が成功。足したテストは iOS 6 件・Android 6 件で、iOS は約 16 秒伸びた — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 short-list-append-jumps-to-end [点検] 統合確認 OK dd891e7 (4 系統の合計 8 分 20 秒 / 上限 10 分。iOS 本体 666・iOS Sample 48・Android 本体 558・Android Sample 164 件、失敗 0) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 short-list-append-jumps-to-end [起動] 蒸留担当 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-28 short-list-append-jumps-to-end [決定] core/ADR-0041 を自動承認した (先頭と末尾の両方を表示しているときの末尾への挿入は、足した分が 1 画面に収まるときだけ末尾に留める)。core/ADR-0018 の一部改訂で、範囲は委任状の例外のとおり — 根拠: 委任状の自動承認と任せない判断の例外 / 覆すコスト: 高 (両 OS の既定の動きと ADR に及ぶ) / 記録: kasane/decisions/core/0041
- 2026-12-28 short-list-append-jumps-to-end [見送り] 足した分の測り方・「1 画面」を枠の高さとすること・列数が同時に変わる差し替えを対象にしないことは、内部に閉じて可逆なため ADR にしない — 根拠: 蒸留担当の判断 / 覆すコスト: 低 / 記録: 概念の文書・archive の proposal.md
- 2026-12-28 short-list-append-jumps-to-end [見送り] 概念の文書の分割 (提案)。散文が `collection-engine.md` は約 21,200 字、`compose-wrapper.md` は約 12,000 字で、目安の 10,000 字を超えている (どちらもこの変更より前から) — 根拠: 蒸留担当の提案 / 覆すコスト: 低 / 記録: —
- 2026-12-28 short-list-append-jumps-to-end [点検] 蒸留 OK bc96cbb。概念の文書 4 枚を更新、ADR 1 件 — 根拠: — / 覆すコスト: — / 記録: archive
- 2026-12-28 ios-pinned-header-jitters-on-append [起動] 項目の担当 (レーン 1) — 根拠: — / 覆すコスト: — / 記録: —
