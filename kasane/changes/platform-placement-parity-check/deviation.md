# Deviation: platform-placement-parity-check

- [付随修正] ios/Sources/KsCollectionView/KsCollectionViewController.swift: 0 件のページングつきの一覧で、配列の更新と同時に出した動きなしの `scrollToStart` が、同じ更新の中の位置の維持 (`keepContentOffsetWhileEmpty`) で前の位置へ戻されるのを、命令を構成を当て終わってから実行する順に変えて直した。理由: 命令を実行する順は design.md「命令の途中で起きること」のために触る行で、残すと着地の約束が破れる (2026-12-26)
