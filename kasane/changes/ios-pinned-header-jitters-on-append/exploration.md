# Exploration: ios-pinned-header-jitters-on-append

## 課題 / 動機

iOS で、グループの見出しを固定した一覧の末尾を表示しているとき、末尾に項目を足すと、固定中の見出しが、動きの間 (約 0.3 秒) だけ止まる位置から外れて動く。止まった後の位置は合う。

余白の変更などの特別な条件は要らない。日付の見出しを固定したチャットやログのように、末尾を見ながら項目が増える画面で、追加のたびに起きる。

測った値 (iOS 27.0 のシミュレータ。止まる位置は 62pt。描かれている位置を約 8ms おきに記録):

| 末尾への追加 | 動きの始めの位置 | 動きの間の最小 |
|---|---|---|
| 44pt の行 1 件 | 61 | 45 |
| 不揃いな行 3 件 | 59 | -10 |
| 下の余白 50 → 120 も同時 | 0 | 記録なし |
| 行間 0 → 6 も同時 | -1 | -18 |

- 見つけた文脈: 起票消化 backlog-20261227 の `ios-append-stops-short-of-end` の独立レビュー (`kasane/changes/archive/2026-12-27-ios-append-stops-short-of-end/review-001.md` の Minor)。その変更の前からある
- 固定の位置を決める箇所: `ios/Sources/KsCollectionView/KsCompositionalLayout.swift` の `pinnedGroupHeaderAttributes(from:pinning:)`。その時点の表示位置から決める
- 末尾に留める動きの箇所: 同じファイルの `finalizeCollectionViewUpdates()` と、`KsCollectionViewController.swift` の `settleContentBottomIfKept()`
- 今の扱い: `kasane/concepts/ios/architecture/collection-engine.md` の「末尾を表示中の末尾への追加」に限界として書いてある

## 検討した選択肢 (却下案と理由を含む)

## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

未探索 (簡易起票)

- 画面でどのくらい気になるか。数値だけで見つけたもので、録画か実機では見ていない。先に確かめ、気にならなければ破棄する
- 動きの間も止まる位置に保てるか。末尾に留める動き (core/ADR-0018 の 1 つに見える動き) を崩さないこと
- 見出しの高さの変化・押し上げの途中・500 件を超えて塊に割れるグループと重なったときの動き
- iOS 17.5 での値。Android で同じことが起きるか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S。iOS の内部だけに触れる見込み。動きの間の位置に触れるため、確かめる組み合わせは多い)
