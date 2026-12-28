# レビュー結果: ios-release-build-concurrency-warnings (001 回目)

**日付**: 2026-12-28
**判定**: APPROVED

## サマリー

後回しにする処理の型を `@MainActor () -> Void` に揃える、宣言 3 か所だけの変更で、決定事項のとおりに実装されている。利用者役のリリースビルドを修正の前後で流し直し、警告が 2 件から 0 件になることを再現した。処理を送る行・溜める行・呼ぶ行は変わっておらず、公開 API の変更も警告の抑え込みも無い。指摘は無い。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` (always): 変更した行にコメントの追加・変更は無い
- `kasane/handbook/cross/test-execution.md` (テストの実行と結果の報告): 実行件数を下に書いた
- `kasane/handbook/cross/consumer-build-check.md` (利用者の立場のビルドの確認を手元で流す)
- `kasane/handbook/cross/runtime-behavior-verification.md` (不具合修正の完了の判定): 対象はコンパイル時の警告で、実行時の症状ではない。修正前後の比較は、ビルドで取った
- `kasane/handbook/ios/performance-verification.md` (描画・再利用・レイアウト経路に触れるとき): 型の宣言だけの変更で、経路の処理は変わらないので、計測の対象にしなかった
- `kasane/decisions/ios/0011-reorder-by-uikit-drag-and-drop.md`、`kasane/concepts/ios/architecture/reorder-engine.md`: ドロップのセッションが終わってから並びを当てる順番は、保たれている

ロードしたスキル: ksn-review のみ (config の code-review 用のスキルは空)
相手の拠り所: 節なし

## 確認した観点

### 合意スコープの充足

- 変更は、決定事項の 3 か所 (`apply`・`runAfterReorderDropSession(_:)` の引数・`KsReorderDrag.workAfterDropSession`) と一致する。スコープ外の変更は無い
- 実装のコミットは exploration.md を書き換えていない。deviation.md は無く、無断の逸脱も見つからなかった

### 処理を送る時点と順番

- `.immediate` の `apply()`、`.nextRunLoop` の `DispatchQueue.main.async(execute: apply)`、`runAfterReorderDropSession` の「終わっていれば `async(execute:)`、まだなら追加」の分岐は、どれも diff に含まれない
- 溜めた処理を取り出して空にし、`forEach` で足した順に呼ぶ箇所 (`ios/Sources/KsCollectionView/KsCollectionViewController+Reorder.swift:289`) も変わっていない。`Task` や `await` による新しい中断点は無い

### 警告を隠しただけになっていないか

- 本体に `nonisolated(unsafe)`・`@preconcurrency` は無い。`@unchecked Sendable` は識別子の型 2 つに前からあるものだけで、今回の変更とは関わらない
- ビルドのログの `-suppress-warnings` は、外部の依存 (Nuke・NukeUI) のコンパイルにだけ付いている。KsCollectionView のコンパイルには、Simulator 向けの x86_64・arm64 と実機向けの arm64 のどれにも付いていないので、0 件は抑え込みの結果ではない
- 直した型は、処理が主スレッドでだけ動くという実態と合っている

### 公開 API

- `KsReorderDrag` は internal の struct、`KsCollectionViewController` は internal の class で、`runAfterReorderDropSession` はその extension の internal のメソッド、`apply` は関数の中の定数。public の宣言は変わっていない

### 証跡の値の再現

`scripts/ci/verify-consumer-ios.py` で流し直した。どの回も `SwiftCompile` の行が 24 行、`BUILD SUCCEEDED` が 2 回で、`evidence/consumer-build-warnings.txt` と一致する。

| 対象 | Xcode | 警告 |
|---|---|---|
| 修正前 (a1f4ca5) | 27.3 (27C47) | 証跡と同じ 2 件 (`+Reorder.swift:256:47`・`KsCollectionViewController.swift:2723:47`)。3 回のコンパイルのそれぞれで出る |
| 修正後 (431a0e0) | 27.3 (27C47) | 0 件 |
| 修正後 (431a0e0) | 27.0 (27A266a) | 0 件 |

修正前は、a1f4ca5 の `ios/` を写しとして渡す `--mode artifact` で流した (証跡は `--mode local`)。ビルドの内容と成功の条件は、どちらの切り替えでも同じ。

### テスト

- 並べ替えのテスト 4 クラスを Debug・iOS 27.0 の Simulator で流し、87 tests / 0 failures (KsReorderEngineTests 58 件を含む)。このビルドでも本体の警告は 0 件
- 全件 (670 件) は流していない。呼び出し元が別に流しており、完了の判定にはその結果が要る
- テストを足していないことは、決定事項のとおりで妥当。戻す・揃える動きの時点は、既存の `KsReorderEngineTests` が確かめている

### 設計品質

- 型の宣言だけの最小の直しで、過剰な作り込みは無い。周りの書き方とも揃っている
- エラー処理・リソースの保持 (`[weak self]`)・性能に関わる変更は無い

## 指摘事項

なし

## アクションプラン

- 実装の修正は不要
- 呼び出し元の全件テストの結果 (実行件数と失敗の件数) を確かめてから、完了にする
