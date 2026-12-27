# Exploration: ios-rows-overlap-on-append-with-padding-change

## 課題 / 動機

iOS で、行の高さが不揃いな一覧の末尾を表示しているとき、末尾への追加と `contentPadding` の変更が同じ更新で届くと、動きの間 (約 0.3 秒) だけ、行どうしが大きく重なって見える。止まった後の位置は合う。

余白が変わらない追加では重ならない (重なり 0pt)。起きそうな場面は、入力欄の高さを `contentPadding` に渡しているチャットで、送信すると、入力欄が縮むのとメッセージの追加が同じ更新になる場合である。

測った値 (シミュレータ。隣り合う番号の行が重なる量の最大。不揃いな行 3 件の追加):

| 同時の変化 | iOS 27.0 | iOS 17.5 |
|---|---|---|
| なし | 0pt | 0pt |
| 下の余白 120 → 50 | 464pt | 524pt |
| 下の余白 50 → 120 | 519pt | 515pt |
| 余白と行間の両方 | 365pt | 262pt |

行間を 6 → 0 に狭める更新でも、行の高さによらず 288pt 重なる。

- 見つけた文脈: 起票消化 backlog-20261227 の `ios-append-stops-short-of-end` (`kasane/changes/archive/2026-12-27-ios-append-stops-short-of-end/evidence/runtime-check.md` の「行の重なりと操作」、`kasane/changes/archive/2026-12-27-ios-append-stops-short-of-end/review-002.md` の Minor)
- いつからか: その変更の前からある。余白と行間の両方が変わる条件だけは、その変更で iOS 27.0 の重なりが 265 → 365pt に増えた
- 原因の見当: 足した行が、UIKit の動きで離れた位置から来る。余白を狭める更新では、前から見えていた行どうしも重なる
- 該当箇所の見当: `ios/Sources/KsCollectionView/KsCollectionViewController.swift` の差分の適用 (`apply`) と `settleContentBottomIfKept()`
- 今の扱い: `kasane/concepts/ios/architecture/collection-engine.md` の「末尾を表示中の末尾への追加」に限界として書いてある

## 検討した選択肢 (却下案と理由を含む)

## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

未探索 (簡易起票)

- 画面でどのくらい気になるか。数値だけで見つけたもので、録画か実機では見ていない。入力欄つきのチャットの形で先に確かめ、気にならなければ破棄する
- 余白の変更を伴う更新で、行の動きをどう見せるか (1 つに見える動きを保つ・この条件だけ動きを省く、など)
- `ios-pinned-header-jitters-on-append` と同じ動きの処理に触れる。一緒に直すか、順に直すか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定 (暫定 S。iOS の内部だけに触れる見込み)
