# Tasks: short-list-append-jumps-to-end

## 1. iOS
- [x] 1.1 `KsCollectionViewController` の留める端の判定に、両方の端を表示しているときの条件を足す。足した行が測られた後、差分のアニメーションの中で末尾へ動かす直前に決める (→ Requirement: 全体が収まる一覧の末尾への挿入は…)
- [x] 1.2 `KsEdgeInsertionTests` に、収まらない追加・収まる追加・1 件ずつ・両端・命令のテストを足す (→ 同 Requirement の全 Scenario)
- [x] 1.3 0 件からの到着が先頭になることを、フッターだけの一覧のテストで固定する (→ Requirement: フッターだけを付けた 0 件の一覧…)

## 2. Android
- [x] 2.1 `KsPositionKeeper` で、両方の端を表示していたときは、挿入を反映した後に足した分が収まるかを確かめてから末尾へ送る (→ Requirement: 全体が収まる一覧の末尾への挿入は…)
- [x] 2.2 `KsPositionKeeper` で、ページングの無い 0 件の一覧の先頭を表示していたら先頭のままにする (→ Requirement: フッターだけを付けた 0 件の一覧…)
- [x] 2.3 `KsCollectionViewGroupingTest` に、1.2・1.3 と同じ条件のテストを足す (→ 全 Scenario)

## 3. 確認
- [x] 3.1 修正の前後で、同じ仮の画面と同じ操作をシミュレータとエミュレータで録画し、動きと位置を比べて `evidence/` に残す (仮の画面はコミットしない)
- [x] 3.2 テスト 4 系統の全件 (iOS 本体は iOS 17.5 でも) と lint を流す
