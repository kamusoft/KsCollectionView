# Exploration: empty-list-scroll-behavior-parity

## 課題 / 動機

項目が 0 件の一覧で、iOS と Android の動きが 2 か所違う。どちらも以前からの差である。

| 場面 | iOS | Android |
|---|---|---|
| 末尾へのスクロールの命令 (`scrollToEnd`) | 動かない | ルートのフッターの下端まで送る |
| 取り直しが 0 件のまま終わったとき | 先頭を表示する | スクロールした位置を保つ |

- 見つけた文脈: `platform-placement-parity-check` (2026-12-27)。起票消化 backlog-20261226 の自律判断ログ (`kasane/backlog-runs/archive/2026-12-27-backlog-20261226/autopilot-log.md`) の `[発見]` の行
- 1 つ目の差は、`kasane/concepts/core/core-model/collection-interaction.md` と `collection-paging.md` に、プラットフォームの差として書いてある。2 つ目は、どの文書にも書いていない (その change で確かめた記録が無いため)
- 起きる場面: 項目が 0 件で、ヘッダーかフッターが高く、画面に収まらないとき

## 検討した選択肢 (却下案と理由を含む)



## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

未探索 (簡易起票)

- 揃えるか、差として残すか。揃えるなら、どちらの動きに合わせるか
- `scrollToEnd` の行き先は、項目があるときも違う (iOS は最後の項目の下端、Android はルートのフッターの枠の下端)。0 件のときだけ揃える意味があるか
- 2 つ目の差を、両プラットフォームで測って確かめる

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S〜M。どちらに合わせるかの判断が要る。両プラットフォームに触れる可能性がある)
