---
scope: process
kind: pain
severity: normal
count: 1
first-seen: 2026-12-26
last-seen: 2026-12-26
evidence:
  - ios-root-header-height-not-remeasured (review-005 の Minor を、起きる条件がまれなことを理由に制約として残して完了報告を出した。今回の変更による後退で core/ADR-0018 に反するため、起動元の指示で直した)
---

## ルール文
レビューの指摘を直さずに「制約」として残す前に、(1) その動きがこの変更の前にも起きていたか、(2) accepted の ADR の決定に反しないか、の 2 点を確かめて結果を書く。この変更で新しく起き、ADR に反するものは、起きる頻度や指摘の重さ (Minor など) によらず、この change の中で直す。

## 経緯
- 2026-12-26 ios-root-header-height-not-remeasured: 末尾を見ている短い一覧で、ヘッダーの縮みと両端への挿入が重なると先頭を表示する件を、まれであることを理由に残しかけた。直し方は数行で、レビュアーが両方の OS で確かめてあった。
