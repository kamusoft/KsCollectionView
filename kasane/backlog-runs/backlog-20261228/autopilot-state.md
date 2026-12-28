# 自律実行の状態: backlog-20261228

実行: 1 回目 (開始 2026-12-28 / 起点 `develop` `f3204c6`)

| 項目 (change-id) | 状態 | ブランチ | マージの SHA | 備考 |
|---|---|---|---|---|
| short-list-append-jumps-to-end | 完了 | `autopilot/backlog-20261228--short-list-append-jumps-to-end` | `dd891e7` | 全体が画面に収まる一覧は先頭と末尾の両方を表示しているため、末尾へまとめて足すと末尾へ移っていた。足した分が 1 画面に収まるときだけ末尾に留め、収まらなければ先頭のままにした (両 OS)。Android で、フッターだけの 0 件の一覧が読み込みで末尾に着く不具合も直した |
| ios-pinned-header-jitters-on-append | 完了 | `autopilot/backlog-20261228--ios-pinned-header-jitters-on-append` | `c516840` | 見出しを固定した一覧の末尾に足すと、iOS 27.0 で見出しが動きの間だけ上へ外れていた (1 件で 16〜33pt、3 件で 47pt)。表示位置と見出しのアニメーションの速さが違ったため。見出しも同じアニメーションの中で動かすようにし、ずれは 0 になった |
| ios-rows-overlap-on-append-with-padding-change | 完了 | `autopilot/backlog-20261228--ios-rows-overlap-on-append-with-padding-change` | `a30c868` | 末尾への追加と余白・行間の変化が同じ更新で届くと、測った行の高さが推定に戻り、行が離れた位置から重なりながら動いていた (チャットの仮の画面で 453〜598pt)。余白・行間の変化を追加より先に確定させ、動きを保ったまま重なりを 0 にした。項目が消える更新と重なる場合は対象外で、今までと同じ |
| ios-prefetched-cell-content-refresh | 完了 | `autopilot/backlog-20261228--ios-prefetched-cell-content-refresh` | `be856a8` | 「全選択」のように親の状態だけを変えてからゆっくり送ると、先に組み立てられていた次の 9 行前後が前の状態のまま出て、次の切り替えまで直らなかった (iOS 27.0・17.5 とも毎回)。画面に入る時点で、古い状態で作られた行だけを作り直すようにした |
| ios-release-build-concurrency-warnings | 蒸留待ち | `autopilot/backlog-20261228--ios-release-build-concurrency-warnings` | `257ff6f` | iOS 本体のビルドで並行性の警告が 2 件出ていた。後回しにする処理の型に、主スレッドで動く印が無かったため。印を付けて、利用者のリリースビルドの警告を 0 件にした |
| ios-self-sizing-layout-loop | 完了 | `autopilot/backlog-20261228--ios-self-sizing-layout-loop` | `9120307` | 今は起きない。原因は、安全領域に重なった行の高さに安全領域の分が入り、測るたびに変わっていたことで、2026-09-26 の変更で解消していた。守りのテストに下端の確認を足した |
