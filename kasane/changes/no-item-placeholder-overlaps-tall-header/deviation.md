# Deviation: no-item-placeholder-overlaps-tall-header

- [付随修正] `android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsAnimatedHeight.kt`: 高さが変わる動きの途中で画面の外へ出た枠は、再び使われたときに測り直されず、途中の高さのまま止まることがあった (行の高さ変化で以前からあった不具合)。0 件の表示が高いとき、縮みかけのフッターの枠が表示の下に残り、末尾の位置がずれるため、この変更の中で直した。確かめるテスト: `KsEmptyDisplayTest.footerHeightInterruptedOffscreenIsMeasuredAgain` (直す前は失敗する) (2026-12-26)
- 「見えている範囲に収まらない部分はスクロールで全体を見られる」の例外 (Android): 大きさを受け取ってから中身を決める Composable (`BoxWithConstraints`・`LazyColumn` など) を含む 0 件の表示は、測る前に自然な高さが分からない。残りの高さ (残りが見えている範囲の半分に満たなければ、見えている範囲の高さ) までに切り詰めて測るため、それより高い中身は一覧のスクロールでは見えない。以前から見えている範囲の高さで切り詰めていた。表示の中でスクロールさせるよう、公開のドキュメントコメントに書いた (2026-12-26)
- 「収まる間、一覧はスクロールしない」の例外 (両プラットフォーム): ヘッダーもフッターも無い一覧で、上下の `contentPadding` の合計が一覧の高さを超えるときは、以前と同じく余白の分だけスクロールでき、0 件の表示も一緒に動く。先頭を表示している間は、安全領域を除いた範囲の真ん中に出る (2026-12-26)
