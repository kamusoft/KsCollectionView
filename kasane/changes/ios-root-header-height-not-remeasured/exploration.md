# Exploration: ios-root-header-height-not-remeasured

## 課題 / 動機

起票元: ../KsAppKMP/kasane/changes/archive/2026-11-08-api-client-file-storage/deviation.md

KsAppKMP のリファレンスアプリの「API (ファイル)」のデモ (iOS) で、KsCollectionView 0.1.0-beta.3 の `.header` に、状態によって高さが変わる中身 (知らせ・ログインへ進む操作・容量・行が無いときの状態の表示・言語で変わる文言) を置いた。中身の高さが変わっても、一覧はヘッダーの枠の高さを測り直さず、伸びた中身 (説明の文など) が切り詰められた。内側余白 (`contentPadding`) が変わったときには測り直す。KsAppKMP の ksn-autopilot の起票消化 (backlog-20261108、2026-11-08) の実装中に見つかった。

KsAppKMP 側の回避: ヘッダーの高さを変えうる値が変わるたびに、下の内側余白を 0.5pt 切り替えて一覧に測り直させている。行があるときは、内側余白が変わると一覧が先頭の行の位置を保とうとして伸びたヘッダーが上へ押し出されるため、測り直させた後に `KsScrollController.scrollToStart` で先頭へ戻している (`../KsAppKMP/apps/reference/iosApp/iosApp/Views/Api/ApiFileDemoContent.swift` の `headerRevision`・`remeasureNudge`・`.onChange(of: headerLayoutKey)`)。ライブラリで直れば、この回避を外せる。

Android 版で同じことが起きたという記録は無い (KsAppKMP の Android の画面は回避を入れていない)。

提案する対応 (判断は KsCollectionView に委ねる): iOS エンジンで、ルートのヘッダーの中身の大きさの変化を拾って測り直す。

## 検討した選択肢 (却下案と理由を含む)

## 決定事項

## ADR 候補 (作成済み: ADR-NNNN / 未起票: ...)

## 未決の論点

- 未探索 (簡易起票)
- 再現の条件 (ヘッダーの中身の高さが状態で変わる・行の有無・グリッドかリストか) と、iOS エンジンでヘッダーの中身の大きさの変化を拾って測り直せるか
- 測り直したときに、行があるときのスクロールの位置をどう保つか (先頭の行の位置を保つか、伸びたヘッダーの先頭を見せるか)
- Android 版の同じ条件でのふるまいの確かめ

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定
