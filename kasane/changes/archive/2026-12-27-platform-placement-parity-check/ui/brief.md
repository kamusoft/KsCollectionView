# UI Brief: platform-placement-parity-check

## 画面と状態

ライブラリ本体 (Android) の見え方のうち、利用者が渡した中身の置き場だけを変える。色・大きさ・文言は変えない。

- 狭いヘッダー・見出し・フッター (通常): 一覧に、自然な幅のルートのヘッダー・グループの見出し・ルートのフッターを渡した状態。どれも水平の中央
- 画像の代わりの表示 (読み込み中と失敗): 2 列の画像のグリッドで、枠より小さい表示を `loading` / `failure` に渡した状態。どちらも枠の中央

iOS の見え方は変えない (すでに中央)。

## リファレンス注釈

references/ なし。

## デザイントークン参照

ライブラリは色も文言も持たない。モックの色は Sample のテーマと同じ値で、照合用の画面で同じ値を使う。

## 承認モック

委任状の「対象」の表の承認済みモック (`kasane/backlog-runs/backlog-20261226/artifacts/platform-placement-parity-check/`)、2026-12-26 承認。Android。正とするのは配置と色で、文言は架空の例。

| 画面と状態 | 画像 | 元の HTML |
|---|---|---|
| 狭いヘッダー・見出し・フッター (通常) | `mock/approved-narrow-header-normal.png` | `mock/narrow-header.html` |
| 画像の代わりの表示 (読み込み中と失敗) | `mock/approved-image-slot-loading-and-failure.png` | `mock/image-slot.html` |

## 照合結果

verification/ の各画像と承認モックの approved-*.png を照合し 2026-12-26 自動照合 (ksn-autopilot、オーナー未確認)。

| 画面と状態 | Android | 判定 |
|---|---|---|
| 狭いヘッダー・見出し・フッター (通常) | `verification/after-narrow-header-normal.png` | 一致。見出しの帯はモックより約 4dp 高い (利用者の中身の文字の行の高さの差で、置き場には関わらない) |
| 画像の代わりの表示 (読み込み中と失敗) | `verification/after-image-slot-loading-and-failure.png` | 一致。読み込み中の印は標準の部品で、弧の長さは回転の途中で変わる |

- 修正前の同じ画面: `verification/before-narrow-header-normal.png`・`verification/before-image-slot-loading-and-failure.png` (左端・左上に寄る)。項目の行・画像の枠の位置と大きさは前後で同じ
- 照合用の画面はモックと同じ中身を一時的に Sample へ差し込んだもので、撮影の後に戻した。見出しの帯は、中身の幅を文字の幅のままにするため、帯の色だけを中身の外まで描いた
