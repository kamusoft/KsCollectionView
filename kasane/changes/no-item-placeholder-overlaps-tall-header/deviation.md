# Deviation: no-item-placeholder-overlaps-tall-header

- **Android の行の高さの補間 (`ksAnimatedHeight`) に、提案に無い直しを入れた** — 高さが変わる動きの途中で画面の外へ出た枠は、再び使われたときに測り直されず、途中の高さのまま止まることがあった (行の高さ変化で以前からあった不具合)。0 件の表示が高いとき、縮みかけのフッターの枠が表示の下に残り、末尾の位置がずれるため、この変更の中で直した。確かめるテスト: `KsEmptyDisplayTest.footerHeightInterruptedOffscreenIsMeasuredAgain` (直す前は失敗する)
