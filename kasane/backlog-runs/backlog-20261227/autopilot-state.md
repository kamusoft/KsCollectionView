# 自律実行の状態: backlog-20261227

実行: 1 回目 (開始 2026-12-27 / 起点 `develop` `f086f64`)

| 項目 | 状態 | ブランチ | マージの SHA | 備考 |
|---|---|---|---|---|
| ios-append-stops-short-of-end | 完了 | `autopilot/backlog-20261227--ios-append-stops-short-of-end` | 61a2fbd | 末尾の位置を、フッターと新しい行の推定の高さで決めていた。同じ更新の中で、高さが決まった後の末尾へ 1 つの動きで合わせる |
| ios-group-header-height-not-remeasured | 蒸留中 | `autopilot/backlog-20261227--ios-group-header-height-not-remeasured` | 95116d5 | 更新の最初に見えている見出しを新しい中身の高さに合わせてから、残りの変化を当てる。500 件を超えるグループと、内側の状態だけの変化も直した |
| android-unspecified-min-item-width-crash | 完了 | `autopilot/backlog-20261227--android-unspecified-min-item-width-crash` | 011a9e1 | 有限でない間隔と `Dp.Unspecified` の最小の幅を不正な入力として扱い、リリースビルドで 1dp / 0 にして表示を続ける |
| empty-list-scroll-behavior-parity | 完了 | `autopilot/backlog-20261227--empty-list-scroll-behavior-parity` | ad7fdc2 | 0 件のまま取り直しが終わったことを状態とインジケータから見分け、Android も先頭を表示する |
| ios-live-cell-count-test-flaky | 完了 | `autopilot/backlog-20261227--ios-live-cell-count-test-flaky` | ff5af40 | 原因は特定できず再現もしない。期限切れをその場で実測値つきの失敗にし、次に落ちたときに原因の手がかりを読めるようにした |
