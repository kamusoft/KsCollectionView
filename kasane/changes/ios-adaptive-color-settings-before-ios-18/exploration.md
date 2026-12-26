# Exploration: ios-adaptive-color-settings-before-ios-18

## 課題 / 動機

iOS で、ライトとダークで値が切り替わる色を、色を受け取る設定に渡すと、iOS 17.5 ではライトの値に固定される見込みである。`library-default-colors-dark-mode` の提案づくりで、相方の提案レビューの指摘 (利用者が指定した外観で値の変わる色の扱いが曖昧) を確かめるために実測して見つけた (2026-10-06、オーナー指示で起票)。

例: Sample の「リスト」は、区切り線「アクセント」で `.listSeparatorColor(SampleTheme.accent)` を渡す (`samples/ios/KsCollectionViewSamples/ListDemoView.swift:42`)。`SampleTheme.accent` はライトで `#2F6FED`、ダークで `#5B8DF6` に切り替わる色で、ダークでは線が `#5B8DF6` で出るのが期待である。

実測の結果 (`kasane/changes/library-default-colors-dark-mode/evidence/proposal-probes.md` の 4):

| iOS の版 | ダークの外観で解決した値 |
|---|---|
| iOS 18.6・26.0・27.0 | ダーク用の値 (期待どおり) |
| iOS 17.5 | ライト用の値のまま |

- 原因の見込み: ライブラリは受け取った SwiftUI の色を、内部で UIKit の色へ変換して持つ (`ios/Sources/KsCollectionView/KsCollectionView.swift:263`・`:277`・`:312` の `UIColor(color)`)。iOS 17.5 では、OS のこの変換が外観で値の変わる性質を落とし、ライトの値だけの色を返す。変換する時点の外観をダークにしておいても結果は同じだった。OS の色 (SwiftUI の標準の文字色) を変換しても同じだった
- 同じ変換を通る設定は 3 つ: 区切り線の色 (`.listSeparatorColor(_:)`)、タップしたときの色 (`.touchFeedback(color:)`)、読み込み中の表示の色 (`.loadingIndicatorColor(_:)`)
- 影響を受けないもの: 外観で値の変わらない色を渡す場合、色を指定しない場合 (ライブラリの既定の色は UIKit の色として持つ)、Android
- Sample は 3 つの設定とも外観で値の変わる色 (配色のアクセント・テキスト副) を渡している。iOS 17 以前のダークでは、ライトの配色の値で出ている可能性がある。Sample では同じ色みの明るさ違いなので目立たないが、利用者が「ライトは黒、ダークは白」のような色を渡すと、ダークで見えない色になる
- ライブラリの最低対応は iOS 16 (`ios/Package.swift`)

確かさの限界: 測ったのは、シミュレータの中で動かした単体の実行ファイルである (色を変換し、外観ごとに解決した値を出すだけ)。アプリの画面の中での見え方は確かめていない。iOS 16 はランタイムが無く測っていない。

調査 (ksn-autopilot 2026-12-26、起点 2248744):

- 利用者の使い方では再現しない。iOS 17.5 でも、一覧を SwiftUI の画面に置くと、区切り線・タップしたときの色・Pull to Refresh の色は、修正なしでダークの値で出る。最初からダークの場合も、表示中に切り替えた場合も同じである。測った値と手順は `evidence/ios17-hosted-measurement.md`
- Sample の「リスト」を iOS 17.5 でダークにして開くと、区切り線「アクセント」は期待どおり `#5B8DF6` で出る (修正なしのビルドの画素)
- ライトの値に固定されるのは、変換した色を、SwiftUI の画面の外の表示の特性で解決したときだけである。次の 2 つがこれに当たる
  - 起票のもとになった単体の実行ファイル (外観だけを指定した特性を自分で作って解決している)
  - 一覧の内部のコントローラを、SwiftUI を通さずに UIKit の窓へ直接置いた本体のテスト
- 利用者はこの状態を作れない。公開している一覧は SwiftUI の View だけで (`ios/Sources/KsCollectionView/KsCollectionView.swift:26`)、コントローラと、それを SwiftUI に載せる部品は内部の型である (`ios/Sources/KsCollectionView/KsCollectionViewController.swift:20`・`KsCollectionRepresentable.swift:3`)
- iOS 17.5 で失敗する既存のテスト (`ios/Tests/KsCollectionViewTests/KsLoadingIndicatorColorTests.swift:294`) も、コントローラを UIKit の窓へ直接置いている。製品の不具合ではなく、テストの置き方で落ちている
- 仕組みの見立て (OS の中は確かめていない): iOS 17 の OS の変換は、SwiftUI の画面が表示の特性に載せる情報から外観を読み、それが無いとライトとして扱う

## 検討した選択肢 (却下案と理由を含む)

- 案 A (推奨): 本体は変えず、iOS 17.5 で落ちるテスト 1 件を、一覧を SwiftUI の画面に置く形へ直す。利用者と同じ使い方を確かめるテストになり、iOS 17.5 でも通る見込み (同じ置き方で測った Pull to Refresh の色は、ライト・ダークとも期待どおりだった)
- 案 B: 何も変えず、この起票を破棄する。iOS 17.5 で本体のテストを流すと、1 件の失敗が残る
- 案 C: 決定事項のとおり本体を直す。試作では、iOS 17.5 で関わるテスト 55 件が通った。ただし利用者から見える結果は変わらず、iOS 17 のためだけの分岐と、変換した色の控えが本体に増える。試作は残していない。作りは次のとおり
  - OS の変換が外観ごとの値を失う色だけを、`Color.resolve(in:)` でライトとダークの 2 つの値に解決して置き換える
  - 同じ色には同じオブジェクトを返す。作り直すたびに「別の色」になり、更新のたびに色を書き直すことになるため

## 決定事項

起票消化 backlog-20261226 の委任の準備でオーナーが決めた (2026-12-26)。

- 起票 `ios-pull-refresh-color-appearance-before-ios-18` を本 change に吸収する。同じ原因と見られ、直す場所もテストも重なるため。吸収した起票の要点は下の「吸収した起票」に写し、元のディレクトリは統合ブランチの最初のコミットで消す
- 受け取った SwiftUI の色を UIKit の色へ変換する処理を内部の 1 か所に集め、iOS 17 では外観ごとに色を解決する形にする。iOS 18 以降の動きは変えない。公開 API は変えない
- iOS 16 は今回直さず、「未確認」と記録する。直し方に使う OS の機能 (`Color.resolve(in:)`) が iOS 17 以上で、手元に iOS 16 のシミュレータも無いため
- iOS 17.5 での本体のテストの全件実行は、本 change の完了確認で 1 回流すだけにし、毎回流す決まりにはしない (cross/ADR-0008)
- 公開の設定 3 つ (区切り線・タップ・読み込み中の表示) を通し、「最初からダーク」と「表示中の切り替え」を確かめるテストを足す

### 吸収した起票 (ios-pull-refresh-color-appearance-before-ios-18、2026-10-06)

- 事象: iOS 17.5 で、外観で値の変わる色を読み込み中の表示の色に指定した一覧を出したまま、表示モードをライトからダークへ切り替えても、Pull to Refresh のインジケータがライト用の色のまま残る
- 失敗するテスト: `ios/Tests/KsCollectionViewTests/KsLoadingIndicatorColorTests.swift` の「色を指定した一覧の表示モードが変わると Pull to Refresh の部品の色が追随する」。iOS 18.6・27.0 では成功する。`library-default-colors-dark-mode` の実装前 (commit b7c22f8) でも失敗する
- 起票時の「このテストは SwiftUI の色の変換を通らない」は、下調べ (2026-12-26、コードの読み取り) で誤りと分かった。テストは公開の設定 `.loadingIndicatorColor(Color(...))` を通る
- 本 change の完了条件: このテストが iOS 17.5 で通る。変換を直しても落ちるときだけ、外観が変わったときに部品へ色を渡し直す処理を足す

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

保留 (ksn-autopilot 2026-12-26): 変更不要 — 推奨: 本体は直さず、iOS 17.5 で落ちるテスト 1 件だけを、一覧を SwiftUI の画面に置く形へ直す (上の案 A)。利用者の使い方では色が正しく切り替わり、決定事項の「iOS 17 で外観ごとに色を解決する」は、起きていない不具合への対処になるため

- iOS 16 は確かめていない (シミュレータが無い)

起票時に見えていた疑問 (調査の前のもの):

- 最初に確かめること: アプリの画面の中 (Sample の「リスト」をダークで開く) でも、iOS 17 のシミュレータでライトの値で出るか。iOS 16 でも同じか。3 つの設定のそれぞれで起きるか
- 直すなら、どこで直すか (受け取った SwiftUI の色を、変換せずに外観ごとに解決する形にする / UIKit の色を受け取る入口を足す / iOS 17 以前の制限として文書に書くだけにする)
- 既存のテストは、外観で値の変わる UIKit の色を内部の設定に直接入れて確かめており、公開の設定 (SwiftUI の色を受け取る入口) を通していない (`ios/Tests/KsCollectionViewTests/KsLoadingIndicatorColorTests.swift` の表示モードのテスト)。公開の入口を通すテストが要るか
- `library-default-colors-dark-mode` のデルタスペックは「指定した色にライブラリは手を加えない」とだけ約束し、外観で値の変わる色の追随は約束していない。この change でその約束を足すか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: S

案 A ならテスト 1 ファイルだけ、案 C でも iOS の色の設定の内部だけを触る。どちらも公開 API は変わらない。
