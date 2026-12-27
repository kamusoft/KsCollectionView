---
scope: impl
kind: pain
severity: normal
count: 1
first-seen: 2026-12-27
last-seen: 2026-12-27
evidence:
  - ios-group-header-height-not-remeasured (差分の適用より前に、次の配列から見出しの中身を作る処理が、重複した安定 ID を後勝ちで畳む正規化を通していなかった。release で見出しの件数が行と食い違う。相方の second-opinion-code-002 だけが Major で検出し、ホスト側の review-002 は APPROVED だった)
---

## ルール文
差分の適用より前に、届いた配列を直に読む処理を足すときは、適用の経路がその配列に掛けている正規化 (重複した安定 ID の扱い・不正な値の置き換えなど) を列挙し、同じ関数を通した結果を読む。debug では停止し release では続行する不正入力があれば、release の構成でその入力を流して、先に読んだ結果と適用後の表示が一致することを確かめる。

## 経緯
- 2026-12-27 ios-group-header-height-not-remeasured: 3 件に畳まれる 4 件の配列で、見出しが 4 件として作られた。debug では重複の検知で止まるため、ふつうのテストには表れない。適用と同じ関数で畳んでから区切る形に直した。関連: [[check-tests-exercise-production-path-before-accepting-green]]
