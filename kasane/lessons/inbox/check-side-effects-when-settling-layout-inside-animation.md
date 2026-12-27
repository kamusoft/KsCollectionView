---
scope: impl
kind: pain
severity: normal
count: 1
first-seen: 2026-12-27
last-seen: 2026-12-27
evidence:
  - ios-append-stops-short-of-end (`UIView.animate` の中で一覧のレイアウトを確定させる直しが、最終位置のテストを通ったまま、行の重なりと、動きの間の操作の停止を起こしていた。review-001 が Major 2 件として検出)
---

## ルール文
`UIView.animate` の中で一覧の表示位置やレイアウトを確定させる処理を足したときは、独立レビューに出す前に、動きの間の次の 3 つを数値で確かめ、テストの表明に入れる: (1) 新しく載ったセルと補助ビューの中身に、大きさや位置の動きが付いていない、(2) 隣り合う番号の行が画面の上で重ならない、(3) 動いている行の上の点を `hitTest` すると行の中身に届く。最終位置だけの表明で完了にしない。

## 経緯
- 2026-12-27 ios-append-stops-short-of-end: (1) は実装中に見つけて直したが、(2) と (3) は独立レビューが動きの過程を測るまで気づかなかった (`lessons/code-review.md` の L-002 が効いた例)。
