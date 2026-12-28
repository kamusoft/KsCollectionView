# Deviation: short-list-append-jumps-to-end

- 蒸留時に反映: concepts・core/core-model/collection-items.md と、core/ADR-0018 を一部改訂する ADR — この決まりは末尾にだけ項目が入ったときのもの。前からある項目の間にも同時に入り、末尾にも入る差し替え (例: `[A, B]` → `[A, 新しい 50 件, B, 新しい 2 件]`) は、最後の前からある項目より後ろだけを足した分と数えるため、末尾へ移る (両 OS。review-001.md)
- 蒸留時に反映: concepts・ios/architecture/collection-engine.md、android/architecture/compose-wrapper.md — 足した分の高さは、見えている足した行の平均の高さと、画面の外の行の数で数え、見出しは別に数える。iOS は差分のアニメーションの中 (`finalizeCollectionViewUpdates`) で、見える行が測られてから決める。Android は挿入を反映した次のフレーム (`followEnd` の始め) で決める
