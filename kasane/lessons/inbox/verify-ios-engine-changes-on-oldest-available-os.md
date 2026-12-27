---
scope: process
kind: success
severity: normal
count: 1
first-seen: 2026-12-27
last-seen: 2026-12-27
evidence:
  - ios-append-stops-short-of-end (新しいセルの動きを `layoutSubviews` で止める直し方が、iOS 27.0 では足りたが 17.5 では足りず、委任状の「完了の前に iOS 17.5 でも本体のテストを全件流す」という方針で両方の OS を確かめて分かった)
---

## ルール文
iOS の本体のコードを変える作業をワーカーに渡すときは、最新の OS に加えて、手元で動かせるいちばん古い OS のシミュレータでも本体のテストを全件流し、直した動きの前後の数値も両方の OS で採ることを、コンテキストパッケージの完了条件に書く。

## 経緯
- 2026-12-27 ios-append-stops-short-of-end: iOS 17.5 では、セルの中身がセルの `layoutSubviews` の外で配置されるため、27.0 で確かめた直し方のままでは中身が大きさ 0 から広がって見えた。
