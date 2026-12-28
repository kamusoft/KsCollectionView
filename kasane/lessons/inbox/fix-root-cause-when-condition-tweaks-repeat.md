---
scope: impl
kind: pain
severity: normal
count: 1
first-seen: 2026-12-27
last-seen: 2026-12-27
evidence:
  - platform-placement-parity-check (iOS で命令のスクロールの途中に更新が届いたときの行の飛びを、表示位置をずらすかどうかの判定の条件を変えて直し続け、独立レビューの 4〜6 周目で、毎回別の条件の飛びが見つかった。ずらした後に行が実測されてもう一度動くという原因を直すと、7 周目で収まった)
---

## ルール文
同じ症状 (行の飛び・ちらつき・位置のずれ) が、直した次のレビューで別の条件から見つかったら、判定の条件をもう一度変える前に、症状の出るフレームで値を動かしている処理を順に記録し、最後に動かした処理を特定して `evidence/` に書く。直しはその処理に当て、見つかった条件の全部を同じ手順で測り直してから、レビューに出す。

## 経緯
- 2026-12-27 platform-placement-parity-check: 「ずらす量」と「ずらしてよい条件」の直しが 2 周続いた。どの周も指摘は別の条件だったため、同じ問題のくり返しと気づきにくかった。原因への直しは約 15 行で、レビュアーの 48 条件と担当の 9 条件の飛びが 0 になった。関連: [[tabulate-simultaneous-change-combinations-before-position-fix]] (あちらは、書く前に組み合わせを並べる規律)、[[settle-review-findings-repeated-across-cycles]] (あちらは、同じ指摘が残り続ける場合)
