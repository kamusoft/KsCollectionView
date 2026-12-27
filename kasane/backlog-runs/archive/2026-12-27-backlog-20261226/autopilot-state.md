# 自律実行の状態: backlog-20261226

実行: 1 回目 (開始 2026-12-26 / 起点 `develop` `8d2efea`)

| 項目 | 状態 | ブランチ | マージの SHA | 備考 |
|---|---|---|---|---|
| ios-root-header-height-not-remeasured | 完了 | `autopilot/backlog-20261226--ios-root-header-height-not-remeasured` | `82a63b3` | 表示中にルートのヘッダー / フッターの中身の高さが変わっても、枠が前の高さのまま残って中身が切れていた。中身を外さずに測り直して枠を合わせ、ヘッダーが見えていれば行を下へ押し、画面の外なら見えている行を保つ |
| ios-adaptive-color-settings-before-ios-18 | 完了 | `autopilot/backlog-20261226--ios-adaptive-color-settings-before-ios-18` | `0fd5813` | 利用者の使い方では iOS 17.5 でも再現しなかった。保留の後、オーナーの判断 (2026-12-27) でテストだけを直した。落ちていた 2 件が通り、本体は変えていない |
| ios-invalid-input-handling-gaps | 完了 | `autopilot/backlog-20261226--ios-invalid-input-handling-gaps` | `0c1b402` | リリースビルドで、誤ったレイアウトの値 (最小の幅 0・有限でない間隔など) が落ちるか、警告なしに続いていた。同じテンプレートのキーの二重登録とあわせて 1 つの窓口で検査し、デバッグビルドでは停止、リリースビルドでは警告を出して表示を続ける |
| android-sample-status-bar-contrast | 完了 | `autopilot/backlog-20261226--android-sample-status-bar-contrast` | `8665b75` | Sample が上端のアイコンの明暗を指定しておらず、Android 15 以降で明るい下地に白い時刻と電池が載っていた。起動時に `enableEdgeToEdge()` を呼び、明暗を Sample の外観に合わせた。README の 6 枚も撮り直した |
| no-item-placeholder-overlaps-tall-header | 完了 | `autopilot/backlog-20261226--no-item-placeholder-overlaps-tall-header` | `64edf82` | 項目が 0 件のときの 3 つの表示を画面の真ん中に重ねていたため、高いヘッダーの操作を隠していた。ヘッダーとフッターの間に中身の一部として置き、余裕があれば真ん中、足りなければヘッダーのすぐ下に出してスクロールで見えるようにした (両プラットフォーム) |
| platform-placement-parity-check | 完了 | `autopilot/backlog-20261226--platform-placement-parity-check` | `8f126c8` | iOS のスクロールの命令は、余白・固定の見出し・行の高さの変化を知らない標準の動きに任せていて着地がずれ、Android は幅の狭い中身を左端・左上に置いていた。命令を余白の内側に一方向で着地させ、狭いヘッダー・フッター・見出しと画像の代わりの表示を中央に揃えた |
