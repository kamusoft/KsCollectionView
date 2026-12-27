# Exploration: ios-live-cell-count-test-flaky

## 課題 / 動機

iOS 本体のテスト `KsCollectionEngineTests` の「2000件を全件走査しても同時生存セルを可視範囲と再利用プールに留める」が、テスト 4 系統を同時に流したときに 1 回落ちた (2026-12-26)。同時に生存しているセルの数が、上限 (見えているセルの数の 4 倍) に対して 2,000 件だった。

- 見つけた文脈: 起票消化 backlog-20261226 の事前点検 (起票消化 backlog-20261226 の自律判断ログ (`kasane/backlog-runs/archive/2026-12-27-backlog-20261226/autopilot-log.md`) の `[発見]` の行)
- 落ちていない実行: 順に流した全件、単独の 3 回、その後の全件 (統合確認と受け入れ検証)。落ちたのは作ったばかりのシミュレータでの最初の実行だった
- 原因は未確認。負荷か、作ったばかりのシミュレータの初回起動で揺れる見込み
- 今の扱い: 起票消化では iOS 本体を単独で流す形にして避けた
- 該当箇所: `ios/Tests/KsCollectionViewTests/KsCollectionEngineTests.swift` のこのテストと、待つ部品 `settledLiveCellCount(in:below:)`

## 検討した選択肢 (却下案と理由を含む)



## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

未探索 (簡易起票)

- 負荷をかければ再現するか
- テストの待ち方の問題か、負荷がかかるとセルが本当に解放されないか (後者なら製品の問題)
- 規約 (`kasane/handbook/cross/test-execution.md` の「収束を待つアサーション」) に合った待ち方になっているか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S。テストの待ち方だけなら 1 ファイル)
