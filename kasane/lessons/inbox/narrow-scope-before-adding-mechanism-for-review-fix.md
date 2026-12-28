---
scope: impl
kind: pain
severity: normal
count: 1
first-seen: 2026-12-28
last-seen: 2026-12-28
evidence:
  - ios-rows-overlap-on-append-with-padding-change (review-001 の Minor「消える項目で新しいテンプレートが呼ばれる」を、消える項目の中身を空にする仕組みを足して直したところ、残るグループの見出しが空になる Major と、iOS 17.5 で動きが崩れる Minor を review-002 が検出した。項目が消える更新を対象から外すと、どちらも解消した)
---

## ルール文
独立レビューの指摘を直すのに新しい仕組み (特別扱いの分岐・状態・空の代用品) が要ると分かったら、足す前に、指摘の出た条件を変更の対象から外して起点の動きに戻す案を書き出す。起票の場面がその案でも直るなら、対象を狭める案を採り、残る症状を報告に書く。仕組みを足す案を採るなら、狭める案では足りない理由を `exploration.md` か `deviation.md` に書く。

## 経緯
- 2026-12-28 ios-rows-overlap-on-append-with-padding-change: review-001 の推奨修正には対象から外す案も並んでいたが、仕組みを足す方を選び、次の周で新しい Major を生んだ。対象を狭めた 3 周目は、コードが減り、測った 10 通りの更新が起点と同じ動きに戻って APPROVED になった。関連: [[fix-root-cause-when-condition-tweaks-repeat]] (あちらは、同じ症状が別の条件で見つかり続ける場合)
