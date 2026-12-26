# Deviation: platform-placement-parity-check

- [付随修正] ios/Sources/KsCollectionView/KsCollectionViewController.swift: 0 件のページングつきの一覧で、配列の更新と同時に出した動きなしの `scrollToStart` が、同じ更新の中の位置の維持 (`keepContentOffsetWhileEmpty`) で前の位置へ戻されるのを、命令を構成を当て終わってから実行する順に変えて直した。理由: 命令を実行する順は design.md「命令の途中で起きること」のために触る行で、残すと着地の約束が破れる (2026-12-26)
- design.md「命令の途中で起きること」(項目の追加・削除・並べ替え・行の高さの変化): spec では差し替えの動きの付け方に触れていない → 自律判断により、自前で進めている命令の途中に届いた差し替えは、差分のアニメーションを付けずに当てる。理由: 付けると画面が 0.1〜0.2 秒空き、行き先の行が逆向きに動いて「一方向で着地する」を満たせない (レビュー 1 周目の指摘) (2026-12-26)
