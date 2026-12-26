# UI Brief: no-item-placeholder-overlaps-tall-header

## 画面と状態

ライブラリ本体の、項目が 0 件の一覧。0 件の表示そのものの見た目 (標準の読み込み中の印・利用者が差し替えた中身) は変えず、置き場だけを変える。

- ヘッダーなし・空: 上下の安全領域を除いた範囲の真ん中 (今と同じ)
- 低いヘッダー + フッター・最初の読み込み中: ヘッダーとフッターの間の真ん中。フッターは一覧の下端まで下がり、画面の下端のバーの裏まで続く (下の `contentPadding` が無いとき)
- 見えている範囲に届くヘッダー + フッター・失敗: 表示はヘッダーのすぐ下。フッターは表示のすぐ下で、はじめは画面の外
- 同じ一覧を下までスクロール: 表示とフッターの全体が見える

組み合わせごとの期待する配置は proposal.md の「配置の決まり」と「切り替わりと操作のときの動き」の表。

## リファレンス注釈

references/ なし。

## デザイントークン参照

ライブラリは色も文言も持たない。モックの色は Sample のテーマと同じ値で、照合用の画面で同じ値を使う。

## 承認モック

委任状の「対象」の表の承認済みモック (`kasane/backlog-runs/backlog-20261226/artifacts/no-item-placeholder-overlaps-tall-header/`)、2026-12-26 承認。両プラットフォーム共通。正とするのは配置と色で、文言は架空の例。

| 画面と状態 | 画像 |
|---|---|
| ヘッダーなし・空 | `mock/approved-empty-list-no-header.png` |
| 低いヘッダー・最初の読み込み中 | `mock/approved-empty-list-short-header.png` |
| 背の高いヘッダー・失敗 | `mock/approved-empty-list-tall-header.png` |
| 背の高いヘッダー・失敗、下までスクロール | `mock/approved-empty-list-tall-header-scrolled.png` |

元の HTML は `mock/empty-list.html`。

## 照合結果

verification/ の各画像と承認モックの approved-empty-list-*.png を照合し 2026-12-26 自動照合 (ksn-autopilot、オーナー未確認)。

| 画面と状態 | iOS | Android | 判定 |
|---|---|---|---|
| ヘッダーなし・空 | `verification/ios-no-header.png` | `verification/android-no-header.png` | 一致。両プラットフォームとも、修正前のライブラリで同じ画面を撮った画像と 1 画素も違わない |
| 低いヘッダー・最初の読み込み中 | `verification/ios-short-header.png` | `verification/android-short-header.png` | 一致。読み込み中の印は各プラットフォームの標準の形 |
| 背の高いヘッダー・失敗 | `verification/ios-tall-header.png` | `verification/android-tall-header.png` | 一致。Android は文字の行の高さがモックより大きく、表示の始まりが少し下がる |
| 同、下までスクロール | `verification/ios-tall-header-scrolled.png` | `verification/android-tall-header-scrolled.png` | 一致 |

- 修正前の同じ画面: `verification/before-ios-tall-header.png`・`verification/before-android-tall-header.png` (失敗の表示がヘッダーの操作に重なる)
- モックの「ヘッダーなし」は画面の下端までの真ん中に描かれているが、実装は決定の文言どおり下端の安全領域を除いた真ん中に置く (今と同じ)
- 照合用の画面はモックと同じ中身を一時的に Sample のルートへ差し込んだもので、撮影の後に戻した。iOS の「ヘッダーなし」以外の 3 枚は、表示の上端を画素の境目に丸める直し (最大 0.5 画素) の前に撮った
