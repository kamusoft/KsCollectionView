# Exploration: short-list-interleaved-insert-jumps-to-end

## 課題 / 動機

全体が画面に収まる短い一覧に、前からある項目の間と末尾の両方へ新しい項目が入ると、まとめて足したときでも、一覧が先頭から末尾へ移る。iOS と Android の両方で起きる。

起きる場面は、手元の数件に、同期で届いたデータが並び順 (日付順など) で混ざる画面である。同期の直後に、一覧が末尾へ飛ぶ。

例: `[A, B]` を `[A, 新しい 50 件, B, 新しい 2 件]` にする差し替え。レビューの一時的なテストで確かめた値は、iOS の表示位置が 4,116pt (末尾と同じ)、Android も末尾だった。

- 見つけた文脈: 起票消化 backlog-20261228 の `short-list-append-jumps-to-end`。その変更で、末尾にだけ項目が入るときは、足した分が 1 画面に収まるときだけ末尾に留めるようになった (core/ADR-0041)。間にも入る差し替えは、決めた範囲の外なので直していない
- 記録: `kasane/changes/archive/2026-12-28-short-list-append-jumps-to-end/` の `review-001.md` の Minor と `deviation.md`。測ったのは 1 周目のレビューのときのコードで、その後の版では測り直していない
- 原因: 足した分を「前からある最後の項目より後ろ」だけで数える。上の例では 2 件しか足されていないと見て、1 画面に収まるので末尾に留める
- iOS の箇所: `ios/Sources/KsCollectionView/KsCollectionViewController.swift` の `edgeAfterMeasuring` と `appendedItemsFitViewport`
- Android の箇所: `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsPositionKeeper.kt` の `keepEdge` と `fitsAppended`
- 今の扱い: `kasane/concepts/core/core-model/collection-items.md` の「全体が収まる一覧の末尾への挿入」に限界として書いてある
- KsAppKMP の同期のデモ (案内 1 件の後ろに 1,000 件が届く) は末尾にだけ入るので、この件には当たらない

## 検討した選択肢 (却下案と理由を含む)

なし (未検討)。考えられる形は次のとおり。

- 先頭と末尾の両方を表示していたときは、間に入った分も含めて、増えた分の全体が 1 画面に収まるかで決める
- 今のままにし、アプリが `scrollToStart` で先頭へ戻す

## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

- 未起票: 間にも入る差し替えの扱い。core/ADR-0041 の決定は「末尾にだけ項目が入ったとき」なので、一部改訂か、補う ADR が要る見込み

## 未決の論点

未探索 (簡易起票)

- どの案にするか。チャットの 1 件ずつの追加で末尾を追い続けることは崩さない
- 並べ替え・削除と同時に入る差し替えを、どこまで対象にするか
- 間にだけ入って末尾が変わらない差し替え (`[A, 新しい 50 件, B]`) は、端への挿入に当たらず末尾へ送られない。この動きを変えないこと

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 M。両 OS の既定の動きと、ADR に触れる見込み)
