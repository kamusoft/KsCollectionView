---
scope: process
kind: pain
severity: normal
count: 1
first-seen: 2026-12-28
last-seen: 2026-12-28
evidence:
  - short-list-append-jumps-to-end (提案への相方のレビューを受けた proposal / specs / tasks の修正を、実装と同じコミットに入れたため、verify-001 の逆流検査が、実装より先に直したかを履歴から確かめられなかった)
---

## ルール文
提案のレビューの指摘で proposal / design / specs / tasks を直したら、実装のワーカーを起動する前に、その修正だけを 1 コミットにする。実装のコミットの diff に proposal / design / specs の変更が入っていないことを、`git show --stat` で確かめる。

## 経緯
- 2026-12-28 short-list-append-jumps-to-end: 実装のコミットに、レビューの採用分を反映した提案一式の変更が入った。verify は、内容が採用分と対応することまでは確かめ、順序は呼び出し元の説明によるとした。
