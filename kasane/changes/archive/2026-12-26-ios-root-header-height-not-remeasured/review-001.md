# レビュー結果: ios-root-header-height-not-remeasured (001 回目)

**日付**: 2026-12-26
**判定**: CHANGES_REQUESTED

## サマリー

測り直しの設計 (中身を外さずに測り、自己サイズの結果を伝える経路で渡す) は決定事項に合い、数回までの変化では、枠・表示位置・動きの過程とも決まりどおりに動く。
ただし iOS 27.0 では、同じヘッダーを表示したまま一覧の更新が十数回〜30 回届くか、高さの変化が 8 回ほど続くと、それ以降の高さの変化にまったく追従しなくなる。直すはずだった「中身が切れる」症状がそのまま戻るため、修正が要る。iOS 17.5 では起きない。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/test-execution.md` (テストの追加・実行)
- `kasane/handbook/cross/runtime-behavior-verification.md` (実行時挙動の不具合修正の完了判定)
- `kasane/handbook/cross/scroll-performance-gate.md`・`kasane/handbook/ios/performance-verification.md` (iOS エンジンのレイアウト経路。体感ゲートは委任状の方針で未判定のまま進めるため、判定の欠如は指摘にしていない)
- `kasane/lessons/code-review.md` の L-001 (証跡の数値の再現)・L-002 (動きの過程)
- 決定・概念: core/ADR-0006・0017・0018・0033、ios/ADR-0005・0007・0010、`kasane/concepts/ios/architecture/collection-engine.md`、`kasane/concepts/core/styling/collection-layout.md`

ロードしたスキル: ksn-review、swift-ui-impl-skill
相手の拠り所: 節なし

## 実行したテスト

| 対象 | 端末 | 結果 |
|---|---|---|
| `KsRootSupplementaryHeightTests` | iOS 27.0 | 12 tests / 0 failures |
| `KsRootSupplementaryHeightTests` | iOS 17.5 | 12 tests / 0 failures |
| 関わる 15 クラス (余白の変更・ページング・安全領域・端への挿入・グループ・エンジン・並べ替え・Pull to Refresh・スクロール命令・自己サイズ・SwiftUI 結合と、上の新しいクラス) | iOS 27.0 | 274 tests / 0 failures |

全件は呼び出し元が流すため、流していない。

## 確認した観点

- 仕様充足: 決定事項の各項を、足したテストと一時の試験で確かめた。1 件を除いて満たす (下の指摘)
- 表示位置: ヘッダーがちょうど画面の外に出た前後 (39.5 / 40 / 40.4 / 41 / 45 / 60 / 100pt) で、一覧の更新と内側の変化のどちらで伸ばしても、少しずつ先頭へ戻すと新しい高さになる (iOS 27.0)
- 表示直後の変化: `onAppear`・`task`・次の実行機会・中身の幅の測定の 4 通りで中身の高さが変わっても、ヘッダー・フッターとも追従する (iOS 27.0)
- 幅の変化: 折り返す文のヘッダーの幅を変えると、最初からその幅で表示したときと同じ高さになる
- 動きの過程 (L-002): 画面の更新ごとに、ヘッダーの枠・先頭の行・表示位置を採った。伸びる・縮む・項目の追加と同時のどれでも、途中の値 (推定の高さや行き過ぎ) を挟まず 1 回で切り替わる
- 証跡の数値 (L-001): 測り直しを止めると 12 件中 9 件が失敗し 3 件が通ること (`evidence/runtime-check.md` の 5) を再現した
- テスト: 既存のテストとの重なり・旧い表明の残りは無い。条件の待ち方は既存の部品に従う。更新をくり返す条件が抜けている (下の指摘)
- 設計: accepted の ADR との衝突なし。公開 API の変更なし。コメントは単独で読め、`comment-policy-lint.py` は 0 件
- 範囲: 差分は合意した範囲の中。グループの見出しは直さずに報告されている

## 指摘事項

### [🟠 Major] iOS 27.0 で、更新がくり返し届くとヘッダー / フッターの枠が測り直されなくなる

**該当箇所**: `ios/Sources/KsCollectionView/KsHostingSupplementaryView.swift:67` (`measuredHeight()`)、`ios/Sources/KsCollectionView/KsCollectionViewController.swift:871` (`remeasureVisibleRootSupplementaryViewsIfNeeded()`)

**問題点**: 同じヘッダーを表示したまま更新を重ねると、ある回数から後は、中身の高さが変わっても枠が前の高さのまま固まる。項目 50 件のリスト (SwiftUI の親から更新する条件だけ 12 件) で、1 回ごとにレイアウトが静まるのを待って確かめた。

| 条件 | iOS 27.0 | iOS 17.5 |
|---|---|---|
| 一覧の更新で 40pt ⇄ 140pt を 20 回 | 8 回目まで追従。9 回目から 40pt のまま | 20 回とも追従 |
| SwiftUI の親の状態で 40pt ⇄ 140pt を 20 回 | 同じ (9 回目から 40pt のまま) | 20 回とも追従 |
| 内側の状態だけで 40pt ⇄ 140pt を 20 回 | 15 回目まで追従。16 回目から 140pt のまま | 20 回とも追従 |
| **高さの変わらない更新**を重ねた後に 140pt へ | 4・8・12 回の後は追従。30 回の後は 40pt のまま | 4・8・12・30 回とも追従 |

- 2 秒待ってから同じ高さや別の高さの更新を届けても戻らない。更新の間隔を 30ms から 400ms に広げても同じなので、短い時間に集中したときだけの問題ではない
- いったん画面の外へ送って戻すと、中身が作り直されて直る
- 高さの変わらない更新だけでも起きるため、ヘッダーに入力欄がある画面 (1 文字ごとに親が更新される) や、進み具合を表示する画面では、普通に使っている間に起きうる。起票元の画面も、状態が変わるたびに更新が届く作りである

固まった状態で測ると、中に載せたホスティングビューの `systemLayoutSizeFitting` は新しい 140pt を返し、それを包む `KsHostingSupplementaryView` の `systemLayoutSizeFitting` だけが前の 40pt を返す。`invalidateIntrinsicContentSize()` で控えが捨てられるのは中のビューまでで、包む側の制約の解き直しが、くり返すうちに効かなくなっている (OS の内部の理由は調べていない)。

**推奨修正**: 包む側の制約を通さず、ホスティングビューを直接測る。その際、**UIKit が自己サイズで呼ぶ経路も同じ測り方にする**。

- `measuredHeight()` だけをホスティングビューの直接の測定に変えても直らない (試した。7 回目または 9 回目から固まる)。渡した高さを、UIKit が後から包む側の古い値で測り直して戻すためとみられる
- 加えて `KsHostingSupplementaryView` の `systemLayoutSizeFitting(_:withHorizontalFittingPriority:verticalFittingPriority:)` を上書きしてホスティングビューへ委ねると、上の表の 4 条件すべてで追従し、`KsRootSupplementaryHeightTests` の 12 件も通った (iOS 27.0。一時の変更で、元に戻してある)。この上書きはグループの見出しにも効くため、採るならグループのテストも流す

回帰テストも足す。高さの変わる更新を 20 回重ねる条件と、高さの変わらない更新を 30 回重ねた後に変える条件は、今のコードで落ちる。今のテストは、更新を重ねる `test高さが変わらない更新では測り直さない` でも 4 回、内側の変化でも 3 回までなので、この問題を通してしまう。

## 確認していないこと

- アニメーション付きのスクロールの途中でヘッダーの高さが変わったときの動き。本体のテストの環境では、高さを変えない対照でもアニメーション付きのスクロールが進まず、確かめられなかった。証跡にもこの条件は無い
- 指で動かしている間の動き。`evidence/runtime-check.md` の 2 の記録を読んだだけで、測り直していない

## アクションプラン

1. ホスティングビューを直接測る形に直し、UIKit の自己サイズの経路もそろえる (Major)
2. 更新をくり返す回帰テストを足し、iOS 27.0 と 17.5 で流す (Major に含む)
3. 蒸留時に反映する collection-engine.md の行に、包む側の測定がくり返しで効かなくなることを加える
