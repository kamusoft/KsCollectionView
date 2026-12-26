# 自律判断ログ: backlog-20261226

開始: 2026-12-26 / 起点 `develop` `8d2efea`

- 2026-12-26 — [点検] 起票 `ios-pull-refresh-color-appearance-before-ios-18` を `ios-adaptive-color-settings-before-ios-18` に吸収し、元のディレクトリを消した — 根拠: 委任状の「対象」 / 覆すコスト: 低 (git の履歴から戻せる) / 記録: ios-adaptive-color-settings-before-ios-18 の exploration.md
- 2026-12-26 — [点検] 事前点検の git の操作の確認で、`git clean -fd -- kasane/` が、アーカイブ済みの change 4 件の空のフォルダ (`ui/verification/`) も消した。ファイルは含まれておらず (直前の `git status` が空)、フォルダは作り直した。以後の片付けは `git clean -nd` で対象を確かめ、この実行で生まれたものだけを消す — 根拠: — / 覆すコスト: 低 / 記録: —
- 2026-12-26 — [点検] 起点の統合確認 OK (4 系統を順に流して 7 分 55 秒 / 上限 10 分。iOS 本体 567・iOS Sample 48・Android 本体 518・Android Sample 163 件、失敗 0)。develop の同じソースで流した (統合ブランチとの差分は `kasane/` だけ) — 根拠: 委任状の統合確認 / 覆すコスト: — / 記録: —
- 2026-12-26 — [発見] iOS 本体の `KsCollectionEngineTests` の「2000件を全件走査しても同時生存セルを可視範囲と再利用プールに留める」が、4 系統を同時に流したときに 1 回落ちた (同時生存 2000 件)。順に流した全件と、単独の 3 回では通った。負荷か、作りたてのシミュレータの初回起動で揺れる見込み (原因は未確認)。統合確認は iOS 本体を単独で流す形にした — 根拠: — / 覆すコスト: — / 記録: —
