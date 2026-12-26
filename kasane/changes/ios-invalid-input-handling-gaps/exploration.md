# Exploration: ios-invalid-input-handling-gaps

## 課題 / 動機

iOS で、誤った指定 (不正入力) を渡したときの動きが、概念の文書と Android の動きから外れている箇所が 4 つある。変更 `user-docs` で利用者向け Skill を書くとき、書く事実をコードの実物と突き合わせる中で見つけた (2026-10-10)。どれもコードを読んでの見立てで、動かしては確かめていない。`user-docs` はライブラリの挙動を変えないと決めていたので、直さずに起票した (オーナーの決定)。Skill は、今のコードの動きに合わせて書いてある。

- **幅で列の数を決める指定に 0 以下の幅を渡すと、リリースビルドで落ち得る**: `ios/Sources/KsCollectionView/KsLayoutMetrics.swift` の列の数の計算で、最小の幅が 0・列の間隔が 0 のとき、0 での割り算が無限大になり、整数への変換で落ちるように読める。Android は 1 dp として扱って表示を続ける。不正入力はリリースビルドで落とさない方針 (core/ADR-0011) に合わない疑い
- **列の数に 0 以下を渡したとき、リリースビルドで警告のログが出ない**: `ios/Sources/KsCollectionView/KsCollectionLayout.swift` は素の `assert` だけで、リリースビルドでは黙って 1 に丸める。`kasane/concepts/core/styling/collection-layout.md` は「release では警告ログを出して表示を継続」と書いている
- **同じテンプレートのキーを 2 つ登録しても、デバッグビルドで停止しない**: `ios/Sources/KsCollectionView/KsTemplateRegistry.swift` は、デバッグビルドでも後の登録を採用して警告のログを残すだけである。`kasane/concepts/core/core-model/collection-items.md` は「assertion」と書いていて、Android は停止する
- **並べ替えの公開の説明のコメントが、Android の動きを書いている**: `ios/Sources/KsCollectionView/KsCollectionView+Reorder.swift` の `reorder` のコメントの「見出しより上に置けば前のグループの末尾、下に置けば次のグループの先頭」は、`kasane/concepts/core/core-model/collection-reorder.md` では Android の動きで、iOS は別の動き (指を止めた項目との関係で決まる)

出どころ: `user-docs` のレビュー (`review-001.md` の Major) と、実装の報告のスコープ外の発見 (archive 後は `kasane/changes/archive/*-user-docs/`)。概念の文書の側を今のコードに合わせる分は、`user-docs` の `deviation.md` に蒸留送りとして記録してある。

調査 (ksn-autopilot 2026-12-26、起点 a8dc5f7):

- 落ちることをリリース構成で動かして確かめた (`evidence/invalid-layout-before-after.txt`)。最小の幅 0 と列の間隔 0、最小の幅 -8 と列の間隔 8 は 0 での割り算になり、`ios/Sources/KsCollectionView/KsLayoutMetrics.swift:17` の整数への変換で落ちる。最小の幅が NaN・0 に近い正の数 (1e-20) でも同じ箇所で落ちる。最小の幅 -8 と列の間隔 0 は商が負になるため落ちず、1 列で出る (警告なし)
- 有限でない間隔は、行間・列の間隔・グループの間隔・見出しの下の間隔のどれも、NaN でも無限大でも落ちる。負の間隔の検査は `< 0` の比較だけで (`ios/Sources/KsCollectionView/KsCollectionLayout.swift:106`)、NaN と無限大を通す
- 列の数と最小の幅は、値を作るところの `assert` でだけ見ている (`ios/Sources/KsCollectionView/KsCollectionLayout.swift:83`)。リリース構成では何も出ず、列の数は計算の側で 1 に丸まる
- 二重登録は `ios/Sources/KsCollectionView/KsTemplateRegistry.swift:16` が警告のログだけを出す。並べ替えの説明コメントは起票の見立てのとおり Android の動きを書いている
- 停止するようになる使い方が無いかを、`ios/Tests/`・`samples/ios/`・`verification/ios/`・README・`skills/` で探した。0 以下の列数や最小の幅、負の間隔、有限でない間隔、同じキーの二重登録を使っている箇所は無い (負の間隔は、不正入力を確かめる既存のテストだけ)

不正入力の扱いを両プラットフォームで突き合わせた結果 (修正後の iOS)。ほかに外れている行は無い:

| 不正入力 | iOS | Android |
|---|---|---|
| 未登録のテンプレートキー・重複 ID・離れた同じグループの値・しきい値・先読みの固定の幅・空文字の画像のキー | debug は停止、release は警告を出して継続 | 同じ |
| 同じキーの二重登録 | debug は停止、release は警告を出し後の登録で継続 (この change で揃える) | 同じ (`android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsCollectionView.kt:345`) |
| 0 以下の列数 | debug は停止、release は警告を出し 1 列 (同上) | 同じ (`android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsLayout.kt:169`) |
| 0 以下の最小の幅 | debug は停止、release は警告を出し 1 ポイント (同上) | 同じ (1 dp) |
| 負の間隔 | debug は停止、release は警告を出し 0 | 同じ |
| 有限でない間隔・NaN の最小の幅 | debug は停止、release は警告を出し 0 / 1 ポイント (この change で足す) | 検査が無い (この change の範囲は iOS) |

## 検討した選択肢 (却下案と理由を含む)

- **計算の側 (`KsLayoutMetrics`) だけで守る**: 落ちなくはなるが、警告が出ず、有限でない間隔はレイアウトの部品にも渡るため足りない。採らない
- **値を作るところ (`KsCollectionLayout` の初期化) で置き換える**: 公開の `rowSpacing` などが渡した値と違う値を返すようになり、負の間隔の扱いとも分かれる。採らない
- **無限大の最小の幅も 1 ポイントに置き換える**: 今は落ちずに 1 列で出て、Android も 1 列で出す。置き換えると数百列になり、今の表示を壊す。採らない
- **二重登録の検査を、layout 値と同じく表示するとき (controller) に行う**: 登録の表に誤りの控えを持たせて運ぶ手数が増えるだけで、画面に載せる一覧では知らせる時点がほとんど変わらない。採らない

## 決定事項

起票消化 backlog-20261226 の委任の準備でオーナーが決めた (2026-12-26)。

- 4 点とも直す。概念の文書 (今の動きを書いている) ではなくコードの側を、core/ADR-0011 と Android の動きに揃える
- 最小の幅と列の数の検査を、負の間隔を扱っている既存の仕組みに通す。デバッグビルドでは停止し、リリースビルドでは警告を出して 1 以上の値で表示を続ける
- デバッグビルドで停止する時点が、値を作ったときから、一覧に渡して表示するときへ移ることを受け入れる
- 同じテンプレートのキーの二重登録は、デバッグビルドで停止する。今は動いている二重登録のアプリがデバッグビルドで止まるようになることを受け入れる
- 有限でない間隔 (NaN・無限大) も同じ計算で落ちうるため、同じ仕組みで検査する
- 並べ替えの説明コメントは、iOS の動きに合わせて文だけを直す
- 修正前に落ちることは、リリースの構成で 1 回動かして確かめる
- 自律決定 (ksn-autopilot、根拠: 1・2 — オーナーの決定事項と Android の動き): 列の数は 0 以下を 1 に、最小の幅は 0 以下と NaN を 1 ポイントに、間隔は負の値と有限でない値を 0 に置き換える。向き別の列の数は、誤った側だけを 1 にする
- 自律決定 (ksn-autopilot、根拠: 2・4 — Android と今の表示): 無限大の最小の幅は不正入力にしない。今も Android でも、警告なしに 1 列で出る
- 自律決定 (ksn-autopilot、根拠: 2 — Android の動き): 0 より大きく 1 ポイントに満たない最小の幅は、不正入力とはせず (警告も停止もしない)、列の数の計算で 1 ポイントとして扱う。0 に近い正の数で落ちるのを防ぎ、Android の 1 dp の下限と揃う
- 自律決定 (ksn-autopilot、根拠: 1 — 負の間隔を扱っている既存の仕組みに通す): 二重登録も同じ窓口 (`KsInvalidInput`) で知らせる。警告に重なったキーの名前を入れ、画面の描き直しのたびに同じ警告を繰り返さない。リリースビルドのログの category は `template` から `input` に変わる (subsystem は同じ)
- 自律決定 (ksn-autopilot、根拠: 4): 公開の説明コメント (`KsCollectionLayout` の `list`・`grid`、`KsGridColumns` の 3 つ・`KsTemplate` の初期化) に、正しい値の範囲と、誤った値を渡したときの動きを書く
- 自律決定 (ksn-autopilot、根拠: 1 — 決定事項の範囲): 内側の余白 (`contentPadding`) と、有限だが極端に大きい値は対象にしない。決定事項が挙げるのは layout 値の間隔・列の数・最小の幅である
- スクロール性能の体感ゲートには当てない (自律決定、根拠: 2)。検査は構成が届いたときにだけ走り、列の数の計算に足したのは下限の比較 1 回で、正しい値の配置は変わらない
- 蒸留時に反映: concepts・`core/styling/collection-layout.md` — 不正入力の行と表を直す。iOS の release も列数は警告を出して 1 列、最小の幅は警告を出して 1 ポイントで継続する。間隔と最小の幅の NaN、間隔の無限大も iOS では不正入力。「外れている疑いがある」の段落を消す。debug で止まる時点は、一覧に渡して表示するとき
- 蒸留時に反映: concepts・`core/core-model/collection-items.md` — 同じキーへの二重登録の行を、両プラットフォームとも debug は assertion に直し、「iOS の debug で止まらない」の段落を消す

## ADR 候補

なし (core/ADR-0011 の方針に実装を揃える変更で、新しい決定は無い)

## 未決の論点

なし。利用者向け Skill (`skills/{en,ja}/kscollectionview-ios/references/basics.md` の不正入力の表と、その下の `minItemWidth` の段落) は、この change では書き換えない (委任状の方針)。追従が要ることを完了報告に書く

## UI 素材

なし

## 変更級の推奨: S

バグの修正で、公開 API の形は変わらず、layout 値の検査とテンプレートの登録の中で閉じる。不正入力の方針 (core/ADR-0011) は見直さない。デバッグビルドで新しく止まる使い方 (二重登録) は、オーナーが受け入れを決めている
