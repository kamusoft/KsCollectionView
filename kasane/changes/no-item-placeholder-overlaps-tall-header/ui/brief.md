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
