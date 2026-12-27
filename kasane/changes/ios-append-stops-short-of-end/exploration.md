# Exploration: ios-append-stops-short-of-end

## 課題 / 動機

iOS で、終端まで読み込んだページングつきの一覧の末尾を表示しているとき、末尾への項目の追加と `contentPadding` の変更が同じ更新で届くと、新しい末尾の手前で止まる。行の高さが揃った一覧で 76pt、行間の変更では 6pt (iOS 27.0・17.5)。

- 見つけた文脈: `platform-placement-parity-check` のレビュー (`kasane/changes/archive/2026-12-27-platform-placement-parity-check/review-004.md` の「対象外の観察」)。その change の前は 418pt 手前で、付随修正で縮まった残りである
- 該当箇所の見当: `ios/Sources/KsCollectionView/KsCompositionalLayout.swift`
- 今の扱い: `kasane/concepts/ios/architecture/collection-engine.md` の「分かっている限界」に書いてある

別に、行の高さが不揃いな一覧では、余白の変更が無くても、末尾への追加で新しい末尾の手前 (例 43pt) に止まるという報告がある。測定の記録は見つかっておらず、再現の確認から要る (起票消化 backlog-20261226 の自律判断ログ (`kasane/backlog-runs/archive/2026-12-27-backlog-20261226/autopilot-log.md`) の `[発見]` の行 の訂正)。

## 検討した選択肢 (却下案と理由を含む)



## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

未探索 (簡易起票)

- 43pt の件が再現するか。再現するなら、同じ原因か
- 2 つの変化が重なる場面を利用者がどのくらい作るか。直す価値と、位置の処理をさらに複雑にすることの釣り合い

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S。iOS の内部の位置の処理だけに触れる見込み)
