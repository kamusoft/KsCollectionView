# 自律判断ログ: backlog-20261227

開始: 2026-12-27 / 起点 `develop` `f086f64`

- 2026-12-27 — [点検] 起点の統合確認 OK (4 系統の合計 9 分 21 秒 / 上限 10 分。iOS 本体 642・iOS Sample 48・Android 本体 547・Android Sample 164 件、失敗 0)。作りたてのシミュレータの初回の実行を含む。担当と同じ worktree での 2 回目は 7 分 52 秒で、全件成功 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 — [点検] 事前点検 OK: レーン 2 (レーンごとに iPhone 17 / iOS 27.0、レーン 1 に iPhone 15 / iOS 17.5、レーン 2 に Pixel 8 / API 36 のエミュレータ)。担当と同じ条件の確認は、iOS シミュレータの操作ツールだけが許可されず、ほかはすべて通った (今回の項目はテストから操作して確かめるため、使わない)。見張りは通知・メッセージ・停止とも効いた — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 ios-append-stops-short-of-end [起動] 項目の担当 (レーン 1) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 android-unspecified-min-item-width-crash [起動] 項目の担当 (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 android-unspecified-min-item-width-crash [決定] `minItemWidth` の実効値を `KsLayout.kt` に 1 つ置き、表示と先読みの両方で使う — 根拠: 優先順の 4・2 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: exploration.md
- 2026-12-27 android-unspecified-min-item-width-crash [決定] 間隔と `minItemWidth` の警告の文を iOS と同じにし、間隔は誤った項目の名前を 1 件の警告にまとめる (これまでは項目ごとに 1 件。負の値の文も変わる)。列数の警告の文は変えない — 根拠: 優先順の 1・2 / 覆すコスト: 低 (文だけ) / 記録: exploration.md
- 2026-12-27 android-unspecified-min-item-width-crash [決定] 公開の説明コメントは、間隔の扱いに加えて `KsColumns.Adaptive` にも 0 以下・`Dp.Unspecified`・1dp に満たない値の扱いを書く (iOS と同じ内容) — 根拠: 優先順の 1 / 覆すコスト: 低 (コメントだけ) / 記録: exploration.md
- 2026-12-27 android-unspecified-min-item-width-crash [申し送り] 利用者向け Skill の追従が要る: `kscollectionview-android` の `basics.md` (ja・en) の不正な入力の表と、有限でない値の段落 — 根拠: 担当の報告 / 覆すコスト: — / 記録: —
- 2026-12-27 android-unspecified-min-item-width-crash [点検] 所要 23 分 (最長のワーカー: 独立レビュー 14 分)。review-001.md は APPROVED (指摘 0 件)、verify は対象外 (S 級)。足したテスト 2 件の時間は正味 1 秒未満の見込み — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 android-unspecified-min-item-width-crash [点検] 統合確認 OK 011a9e1 (4 系統の合計 8 分 14 秒 / 上限 10 分。iOS 本体 642・iOS Sample 48・Android 本体 549・Android Sample 164 件、失敗 0) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 empty-list-scroll-behavior-parity [起動] 項目の担当 (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 android-unspecified-min-item-width-crash [起動] 蒸留担当 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 android-unspecified-min-item-width-crash [見送り] 警告の文を iOS と同じにしたことと、間隔の警告を 1 件にまとめたことは、コードから読めるため概念の文書に書かない — 根拠: 蒸留担当の判断 / 覆すコスト: 低 / 記録: archive の exploration.md
- 2026-12-27 android-unspecified-min-item-width-crash [見送り] `kasane/concepts/android/architecture/compose-wrapper.md` の分割 (提案)。散文が約 11,400 字で、分割を検討する目安の 10,000 字を超えている (この change より前から) — 根拠: 蒸留担当の提案 / 覆すコスト: 低 / 記録: —
- 2026-12-27 android-unspecified-min-item-width-crash [点検] 蒸留 OK 5382aa2。概念の文書 2 枚を更新、ADR は無し — 根拠: — / 覆すコスト: — / 記録: archive
- 2026-12-27 empty-list-scroll-behavior-parity [決定] 取り直しの終わりは、状態が取り直し中から抜けたときと、インジケータを出し終えたときの早いほうとし、1 回の取り直しで 1 度だけ先頭にする — 根拠: 優先順の 1・2 (iOS に揃える、core/ADR-0021) / 覆すコスト: 低 (1 change の中で閉じる) / 記録: exploration.md
- 2026-12-27 empty-list-scroll-behavior-parity [決定] 「0 件のまま」は、取り直しが始まった反映から終わりまで 0 件だったこととする。取り直し中に変わった後で 0 件になった一覧は今の位置のまま。取り直し中にするのと同時か、その直前に配列を空にした一覧は先頭になる。対象外とした「項目があった一覧が 0 件になったとき」に接する境目 — 根拠: 優先順の 1 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: exploration.md・deviation.md
- 2026-12-27 empty-list-scroll-behavior-parity [決定] 引っ張りの処理が続く間に、状態がもう一度取り直し中に変わったら、新しい取り直しと数え、その終わりでも先頭にする — 根拠: 優先順の 1 (iOS のコードと同じ) / 覆すコスト: 低 (1 change の中で閉じる) / 記録: deviation.md
- 2026-12-27 empty-list-scroll-behavior-parity [決定] 公開の説明コメント (`KsPaging`・`onRefresh`) に、項目が 1 件も無いまま終わったときも先頭を表示することを 1 文ずつ足した — 根拠: 優先順の 1 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: exploration.md・deviation.md
- 2026-12-27 empty-list-scroll-behavior-parity [発見] 項目があった一覧が取り直しの途中で 0 件になると、Android は末尾に収まった位置に残る (テストで確認)。iOS は、コードを読む限り先頭を表示する。対象外のため変えていない — 根拠: — / 覆すコスト: — / 記録: exploration.md
- 2026-12-27 empty-list-scroll-behavior-parity [申し送り] 利用者向け Skill の追従が要る: `kscollectionview-android` の `paging.md` (ja 325 行目付近。en は未確認) の「配列が変わらないまま取り直しが失敗すると、スクロールした位置に残る」が、0 件の一覧では当てはまらない — 根拠: 担当の報告 / 覆すコスト: — / 記録: —
- 2026-12-27 empty-list-scroll-behavior-parity [点検] 所要 22 分 (最長のワーカー: 独立レビュー 1 回目 6 分)。review-001.md・review-002.md とも APPROVED、verify は対象外 (S 級)。足したテスト 3 件は約 0.5 秒 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 ios-live-cell-count-test-flaky [起動] 項目の担当 (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 empty-list-scroll-behavior-parity [点検] 統合確認 OK ad7fdc2 (4 系統の合計 8 分 8 秒 / 上限 10 分。iOS 本体 642・iOS Sample 48・Android 本体 552・Android Sample 164 件、失敗 0) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 empty-list-scroll-behavior-parity [起動] 蒸留担当 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-27 empty-list-scroll-behavior-parity [見送り] 項目があった一覧が取り直しの途中で 0 件になったときの差は、受け入れるかをオーナーが決めていないため、「受け入れた差」の表に入れず、「決めていない」と概念の文書に書いた。iOS の動きはコードを読んだだけで、0 件になるのと取り直しの終わりが同じ更新で届く場合は、どちらのプラットフォームも確かめていない — 根拠: 蒸留担当の判断 / 覆すコスト: 低 / 記録: kasane/concepts/core/core-model/collection-paging.md
- 2026-12-27 empty-list-scroll-behavior-parity [申し送り] 利用者向け Skill の追従に足す: `kscollectionview-android` の `paging.md` (ja 344 行目) の「0 件のまま表示が変わったときは位置を保つ」に、取り直しの終わりの例外が無い。en は未確認 — 根拠: 蒸留担当の報告 / 覆すコスト: — / 記録: —
- 2026-12-27 empty-list-scroll-behavior-parity [点検] 蒸留 OK c028260。概念の文書 3 枚を更新、ADR は無し — 根拠: — / 覆すコスト: — / 記録: archive
- 2026-12-27 ios-live-cell-count-test-flaky [決定] 1 段の待ちの期限を 0.5 秒から 2 秒にした (同じファイルの `waitUntil` と同じ。成功するときは待たない) — 根拠: 優先順の 1・4 / 覆すコスト: 低 (テストの中だけ) / 記録: exploration.md
- 2026-12-27 ios-live-cell-count-test-flaky [決定] 失敗の文に、決められた項目に加えて、待った時間と読み直した回数を載せた — 根拠: 優先順の 1 (原因が読める形) / 覆すコスト: 低 (テストの中だけ) / 記録: exploration.md
- 2026-12-27 ios-live-cell-count-test-flaky [決定] 走査の後の「実測の最大 < 上限」の確認を消した (全段で同じ上限を確かめるため二重になる。上限の 4 倍は変えていない) — 根拠: 優先順の 1 / 覆すコスト: 低 (テストの中だけ) / 記録: exploration.md
- 2026-12-27 ios-live-cell-count-test-flaky [決定] 「セルを作った回数」は、失敗の文では「セルを取り出した回数 (再利用を含む)」と書いた (元の計数が再利用も数えるため) — 根拠: 優先順の 1 / 覆すコスト: 低 (テストの中だけ) / 記録: review-001.md
- 2026-12-27 ios-live-cell-count-test-flaky [発見] 2,000 件になった原因は特定できず、再現もしなかった。走査中に別のアプリを前面に出してもテストのプロセスは前面のままで成功したため、背面化は候補から外れる。落ちたときと同じ 4 系統の同時実行では確かめていない — 根拠: — / 覆すコスト: — / 記録: exploration.md
- 2026-12-27 ios-live-cell-count-test-flaky [申し送り] 次に落ちたとき、読み直した回数が多くても、画面の更新が止まっていた可能性は残る。製品の問題と決める前に、画面の更新の有無を別に確かめる — 根拠: review-001.md / 覆すコスト: — / 記録: review-001.md
- 2026-12-27 ios-live-cell-count-test-flaky [点検] 所要 14 分 (最長のワーカー: 独立レビュー 1 分)。review-001.md・review-002.md とも APPROVED、verify は対象外 (S 級)。テストの件数と、成功するときの時間は変わらない — 根拠: — / 覆すコスト: — / 記録: —
