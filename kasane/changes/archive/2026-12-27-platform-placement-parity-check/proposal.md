# Proposal: platform-placement-parity-check

## Why

iOS と Android で、置かれる位置の決まりが 3 か所で揃っていない。動かして確かめた (exploration.md の調査)。

- コードからのスクロール: 概念の文書は「位置の基準は `contentPadding` の内側」と約束しているが、iOS は余白を見ずに一覧自身の端に合わせる。余白をバーの分に使う一覧では、送った項目がバーの裏に隠れる
- 幅より狭いルートのヘッダー / フッター・グループの見出し: iOS は中央、Android は始端
- 画像の読み込み中・失敗に利用者が渡した表示: iOS は枠の中央、Android は枠の左上

オーナーは 3 点とも揃えると決めた (2026-12-26)。

## What Changes

- 能力 `collection-interaction` (iOS): 項目への命令と末尾への命令を、上下の `contentPadding` の内側に合わせる。固定の見出しの下へ送る命令と先頭への命令は、行やヘッダーの高さが途中で実測に変わっても正しい位置に着く
- 能力 `collection-interaction` (iOS・Android): 見えている範囲 (余白の内側) より高い項目は、中央・末尾合わせでも先頭合わせにする
- 能力 `collection-layout` (Android): 幅より狭いルートのヘッダー / フッター・グループの見出しを水平の中央に置く。ページングを付けた一覧のフッターも同じ
- 能力 `image-loading` (Android): `KsImage` の `loading` / `failure` に渡した表示を、枠の中央に置く
- 公開 API は変えない
- 蒸留時に反映: concepts・core/core-model/collection-interaction.md — 位置の基準が両プラットフォームで揃ったこと、末尾への命令は高い項目でも下端を合わせること、命令の途中の更新・タッチの扱い、まだ表示していない高い項目の限界
- 蒸留時に反映: concepts・core/styling/collection-layout.md、core/core-model/image-loading.md — 狭い中身の横の位置と、代わりの表示の位置
- 蒸留時に反映: concepts・ios/architecture/collection-engine.md — 命令のスクロールを自前で進める条件と理由、してはいけないこと。先頭への命令が途中で止まる件が解消したこと
- 蒸留時に反映: concepts・android/architecture/compose-wrapper.md (と関わる paging-wrapper.md・image-pipeline.md) — 中央に置く場所
- 蒸留時に反映: decisions — design.md の「ADR 候補」

組み合わせごとの期待する動きは design.md の表。

## Non-Goals

- 末尾への命令の行き先の差 (iOS は最後の項目、Android は最後の要素) — オーナーが変えないと決めた
- 0 件での末尾への命令と、0 件のまま取り直しが終わったときの位置の差 — 以前からの差で、オーナーの決定事項に無い
- iOS の、上下の余白が無く固定の見出しも関わらない項目への命令の動き — 標準の動きで正しく着地しているため変えない
- Android の命令のスクロールの動かし方 (推定の高さで送り、着いてから同じ向きだけ直す) — 位置の基準はすでに余白の内側
- 狭い中身が 2 つ以上あるヘッダーの並べ方の差 (iOS は縦に並べ、Android は重ねる) — 別の決まりで、設計の判断が要る
- 利用者向け Skill (`skills/`) の追従 — オーナーが頼んだときに行う (委任状)

## Impact

- 公開 API の変更なし。見え方の変化: Android の狭いヘッダー / フッター・見出しと、画像の代わりの表示が中央に動く。iOS は、上下の余白がある一覧で、命令で送った項目の位置が余白の分だけ動く。オーナーは変化を受け入れると決めた
- 幅いっぱいに広げた中身・ページングの表示・画像の枠の大きさは変わらない。Sample の見出しと帯は幅いっぱいなので、README の画像は変わらない見込み
- iOS で自前で進める動きは、画面の更新が 120Hz の iPhone で、アプリが `CADisableMinimumFrameDurationOnPhone` を宣言していないと 60Hz になる。長さは約 0.3 秒。対象は、これまで位置が正しくなかった命令だけに絞る
- 指のスクロールの経路には処理を足さない。体感ゲート (`handbook/cross/scroll-performance-gate.md`) は未判定としてオーナーへ申し送る (委任状の方針)

## 級: L

公開 API は変えず局所的だが、3 つの能力と両プラットフォームにまたがる。

domain: core
