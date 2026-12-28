---
scope: process
kind: success
severity: normal
count: 2
first-seen: 2026-12-27
last-seen: 2026-12-27
evidence:
  - ios-append-stops-short-of-end (新しいセルの動きを `layoutSubviews` で止める直し方が、iOS 27.0 では足りたが 17.5 では足りず、委任状の「完了の前に iOS 17.5 でも本体のテストを全件流す」という方針で両方の OS を確かめて分かった)
  - ios-group-header-height-not-remeasured (余白が変わると固定しない見出しの枠が推定の高さのまま残る不具合と、見出しの縮みと余白の増加が重なると 4pt ずれる例外は、iOS 17.5 でだけ起きた。両方の OS で組み合わせを測っていたため、前者は同じ変更で直り、後者は仕様に書けた)
---

## ルール文
iOS の本体のコードを変える作業をワーカーに渡すときは、最新の OS に加えて、手元で動かせるいちばん古い OS のシミュレータでも本体のテストを全件流し、直した動きの前後の数値も両方の OS で採ることを、コンテキストパッケージの完了条件に書く。

## 経緯
- 2026-12-27 ios-append-stops-short-of-end: iOS 17.5 では、セルの中身がセルの `layoutSubviews` の外で配置されるため、27.0 で確かめた直し方のままでは中身が大きさ 0 から広がって見えた。
- 2026-12-27 ios-group-header-height-not-remeasured: 新しいテストのうち修正前に落ちる数も、27.0 の 10 件に対して 17.5 では 11 件で、差の 1 件が余白の変化の件だった。
