# Exploration: ios-release-build-concurrency-warnings

## 課題 / 動機

iOS の本体をリリースの構成でビルドすると、並行性の警告が 2 か所で出る。エラーではなく、ビルドは通る。

- 見つけた文脈: 変更 package-distribution の実装で、iOS の利用者役の確認 (`scripts/ci/verify-consumer-ios.py --mode local`) を流したとき。利用者役は本体をリリースの構成でビルドするので、ふだんのテスト (デバッグの構成) では目に入らない警告が出力に現れた (2026-10-09。Xcode 27.0・Swift 6.4)
- 警告の箇所 (実装ワーカーの報告による。警告の全文は記録していない):
  - `ios/Sources/KsCollectionView/KsCollectionViewController+Reorder.swift:256` — 並べ替えのドロップのセッションが終わった後に行う処理を控える関数の中で、受け取った処理を次の周回へ送る行 (`DispatchQueue.main.async(execute: work)`)
  - `ios/Sources/KsCollectionView/KsCollectionViewController.swift:1891` — 適用の時点が「次の周回」のときに、適用の処理を次の周回へ送る行 (`DispatchQueue.main.async(execute: apply)`)
- 警告の種類は、Sendable でない値 (受け取ったクロージャ) の受け渡しとされている
- 動機: 配布を始めると、利用者は本体をリリースの構成でもビルドする。利用者のビルドの出力に、本ライブラリ由来の警告が出る。Swift の版が上がって警告がエラーに変わると、配布物がビルドできなくなる可能性がある

調査 (ksn-autopilot 2026-12-28、起点 a1f4ca5):

- 利用者役のリリースビルドで再現した。警告は 2 件で、行は動いているが箇所は起票の 2 か所と同じ。全文は `evidence/consumer-build-warnings.txt`
  - `ios/Sources/KsCollectionView/KsCollectionViewController+Reorder.swift:256`: `passing non-Sendable parameter 'work' to function expecting a '@Sendable' closure`
  - `ios/Sources/KsCollectionView/KsCollectionViewController.swift:2723`: `converting non-Sendable function value to '@MainActor @Sendable @convention(block) () -> Void' may introduce data races`
- 原因: 後回しにする処理の型が、主スレッドの印の無い `() -> Void` になっている。印の無いクロージャは Sendable とみなされず、`DispatchQueue.main.async(execute:)` に渡すと警告になる。処理の中身は主スレッドでしか動かないので、実際の競合は起きていない
- デバッグの構成でも同じ 2 件が出る (起点の本体を、何も無い状態からデバッグの構成でビルドして確かめた)。リリースの構成に固有の警告ではない
- 受け取ったクロージャを `async(execute:)` で送る箇所は、本体でこの 2 か所だけ。`DispatchQueue.main.async` にクロージャをその場で書くほかの箇所では、警告は出ていない

## 検討した選択肢 (却下案と理由を含む)

- 送り方を `DispatchQueue.main.async { work() }` に変える: 採らない。型を揃えるだけで警告は消え、送る行を変えずに済む
- `Task { @MainActor in }` で送る: 採らない。並べ替えのドロップの後の処理の順番が変わり得る
- `nonisolated(unsafe)` などで警告を抑える: 採らない。型の食い違いが残る
- 型に `@Sendable` を足す: 採らない。主スレッドの印の付いた関数の型は、それだけで Sendable として扱われる

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 1・委任状の「対象」の表): 警告 2 件を直すだけにする。後回しにする処理の型を `@MainActor () -> Void` に揃える。対象は、`applyReorderSnapshot` の中の `apply`、`runAfterReorderDropSession(_:)` の引数、溜めておく `KsReorderDrag.workAfterDropSession` の 3 か所
- 自律決定 (ksn-autopilot、根拠: 4): 処理を送る行 (`DispatchQueue.main.async(execute:)`) と、溜めた処理を呼ぶ行は変えない。適用の時点と順番が、修正の前後で同じになる
- 自律決定 (ksn-autopilot、根拠: 1): 利用者役のリリースビルドを修正の前後に同じ手順で流し、警告が 2 件から 0 件になることを確かめる。CI の検査は足さない。新しいテストも足さない (コンパイルの警告はテストで確かめられず、振る舞いは既存の並べ替えのテストが守っている)
- 公開 API は変わらない (3 か所とも internal か、関数の中の宣言)

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: S (理由)

S。内部の宣言 3 か所の型を揃えるだけで、公開 API も振る舞いも変わらない。
