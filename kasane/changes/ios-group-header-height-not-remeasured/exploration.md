# Exploration: ios-group-header-height-not-remeasured

## 課題 / 動機

iOS で、グループの見出しを表示したまま中身の高さが変わっても、見出しの枠が前の高さのまま残る。40pt の中身を 100pt に変えても、枠は 40pt のままだった (iOS 27.0・17.5 で再現)。

- 見つけた文脈: `ios-root-header-height-not-remeasured` の実装中 (2026-12-26)。起票消化 backlog-20261226 の自律判断ログ (`kasane/backlog-runs/archive/2026-12-27-backlog-20261226/autopilot-log.md`) の `[発見]` の行。その change はルートのヘッダー / フッターだけを直す決定だったため、直していない
- 該当箇所: `ios/Sources/KsCollectionView/KsCollectionViewController.swift` の `updateVisibleGroupHeaders()`。見出しのビューの構成を差し替えるだけで、枠の測り直しをさせていない
- 今の扱い: `kasane/concepts/ios/architecture/collection-engine.md` の「分かっている限界」と、利用者向け Skill `kscollectionview-ios` の `layout.md` に、追従しないことを書いてある

## 検討した選択肢 (却下案と理由を含む)



## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

未探索 (簡易起票)

- 見出しの内側の状態だけで高さが変わる場合と、配列や親の状態の更新で変わる場合の、両方を直すか
- 画面の上端に固定中の見出しの高さが変わったとき、見えている行の位置をどうするか (ルートのヘッダーで決めた「見えていれば行を下へ押し、画面の外なら位置を保つ」に揃えるか)
- Android の見出しが、表示中の高さの変化に追従するか (確かめた記録が無い)
- 直したら、概念の文書の「分かっている限界」と、利用者向け Skill の記述 (追従は `docs-refresh`) も合わせる

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S。iOS だけで、公開 API は変わらない見込み。先行の change はレビューが 6 周になったため、組み合わせの確認は多い)
