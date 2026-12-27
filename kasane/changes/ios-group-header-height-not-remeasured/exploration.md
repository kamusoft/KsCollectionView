# Exploration: ios-group-header-height-not-remeasured

## 課題 / 動機

iOS で、グループの見出しを表示したまま中身の高さが変わっても、見出しの枠が前の高さのまま残る。40pt の中身を 100pt に変えても、枠は 40pt のままだった (iOS 27.0・17.5 で再現)。

- 見つけた文脈: `ios-root-header-height-not-remeasured` の実装中 (2026-12-26)。起票消化 backlog-20261226 の自律判断ログ (`kasane/backlog-runs/archive/2026-12-27-backlog-20261226/autopilot-log.md`) の `[発見]` の行。その change はルートのヘッダー / フッターだけを直す決定だったため、直していない
- 該当箇所: `ios/Sources/KsCollectionView/KsCollectionViewController.swift` の `updateVisibleGroupHeaders()`。見出しのビューの構成を差し替えるだけで、枠の測り直しをさせていない
- 今の扱い: `kasane/concepts/ios/architecture/collection-engine.md` の「分かっている限界」と、利用者向け Skill `kscollectionview-ios` の `layout.md` に、追従しないことを書いてある

調査 (下調べ 2026-12-27、起点 b4707e2。コードの読み取りで、動かしてはいない):

- 使える部品: 中身を外さずに測る `KsHostingSupplementaryView` の `measuredHeight()`、自己サイズを伝える経路、内側の状態の変化を拾う `KsRootSupplementaryPlacement`
- そのまま使えないもの: ルート用の測り直しは位置が 1 つに固定。固定中の見出しの属性は書き換え後の値が返るため、書き換え前の `unadjustedGroupHeaderAttributes` を元にする必要がありそう。見出しの中身はグループの項目から作るので、新しい配列と塊の表が決まる前には新しい高さを測れない
- いちばん難しいのは塊をまたぐ見出し: 場所を取るのは先頭の塊の見出しだけで、2 つ目以降は場所を取らない (ios/ADR-0010)。見えている塊だけを直すと、行が見出しの裏に隠れ、塊の境目で高さが食い違いうる
- core/ADR-0021 はこの問いに答えない (ページングの差し替えの置き方だけを決めている)。関わるのは core/ADR-0015・0017・0018 と、上の先行の決定
- 先行の変更は、更新のくり返し・項目の変化と同時・縮んで末尾を越える・iOS 17.5・両端への挿入の順に、レビュー 6 周で不具合が見つかった。同じ組み合わせを先に表にしてテストに並べる (教訓 `tabulate-simultaneous-change-combinations-before-position-fix`)

## 検討した選択肢 (却下案と理由を含む)



## 決定事項

起票消化 backlog-20261227 の委任の準備でオーナーが決めた (2026-12-27、「承認して始める」)。

- 見えているグループの見出しの中身の高さが変わったら、枠を測り直す。内側の状態 (`@State` など) だけの変化も含める
- 固定中も含めて、見出しのすぐ下の行が、すぐ下に残るように行を動かす。画面の上に出た固定しない見出しでは、見えている行の位置を保つ (`ios-root-header-height-not-remeasured` の決定の延長)
- `ios-append-stops-short-of-end` が完了か保留になってから着手する
- 1 グループが内部の塊に割れる場合 (500 件を超えるグループ) が収まらなければ、割れないグループだけ直し、残りを「分かっている限界」に書いて完了にしてよい
- 切れていた中身が見えるようになる変化に、モックは要らない
- Android は直さない。見出しは一覧の項目として置かれ、追従する見込み (未確認)。確認のテストを足すかは任意
- 蒸留時に反映: concepts — `ios/architecture/collection-engine.md` の「分かっている限界」と、`core/styling/collection-layout.md` のグループの見出しの記述

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

対象の決定は「決定事項」にある (起票消化 backlog-20261227)。下は起票時の疑問

- 見出しの内側の状態だけで高さが変わる場合と、配列や親の状態の更新で変わる場合の、両方を直すか
- 画面の上端に固定中の見出しの高さが変わったとき、見えている行の位置をどうするか (ルートのヘッダーで決めた「見えていれば行を下へ押し、画面の外なら位置を保つ」に揃えるか)
- Android の見出しが、表示中の高さの変化に追従するか (確かめた記録が無い)
- 直したら、概念の文書の「分かっている限界」と、利用者向け Skill の記述 (追従は `docs-refresh`) も合わせる

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: M (iOS の内部だけで公開 API は変わらないが、固定・塊・同時の変化・OS の版の条件が多く、Scenario を先に書く)
