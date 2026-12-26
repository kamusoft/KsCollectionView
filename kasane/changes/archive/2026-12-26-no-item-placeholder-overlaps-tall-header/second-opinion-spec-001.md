# セカンドオピニオン: no-item-placeholder-overlaps-tall-header (spec-001)
**相方**: codex / **label**: so-spec-no-item-placeholder-overlaps-tall-header-001 / **日付**: 2026-12-26 / **対象**: 提案一式 (proposal.md / specs/ / tasks.md / ui/brief.md)
---
**判定は要修正です。** 特に、収まるかどうかの判定、0 件から項目が届くときの位置保持、Pull to Refresh の受付条件を実装前に確定する必要があります。

1. **Major | `proposal.md:20`、`specs/collection-paging/spec.md:7`、`ui/brief.md:8`**  
   **問題点**　「収まる」の基準と中央を求める範囲が文書間で一致していません。片側だけにヘッダーまたはフッターがある場合、proposal は反対側で安全領域と `contentPadding` の大きい方を使い、Scenario は安全領域の境目だけを使います。フッターを揃える端も、proposal では下の余白を含む端、brief ではフッターがバーの裏まで続く位置です。Android の現行グリッドは `contentPadding` をグリッド全体に渡すため、全列にまたがる要素にしても、proposal の「左右の `contentPadding` では狭めない」は満たせません。  
   **推奨修正**　一覧の外枠を基準に、収まり判定、中央の計算、フッター本体の端、余白を含む端を定義してください。非対称の余白、余白が安全領域より大きい片側構成、収まる限界ちょうどのケースを両 OS の結合テストに入れてください。 [proposal.md](kasane/changes/no-item-placeholder-overlaps-tall-header/proposal.md#L18) · [spec.md](kasane/changes/no-item-placeholder-overlaps-tall-header/specs/collection-paging/spec.md#L25) · [ui/brief.md](kasane/changes/no-item-placeholder-overlaps-tall-header/ui/brief.md#L8) · [KsCollectionView.kt](android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsCollectionView.kt#L698)

2. **Major | `specs/collection-paging/spec.md:49`、`proposal.md:38`**  
   **問題点**　「今の位置」と「表示のあった場所」の基準が未定義です。再試行で失敗表示が短い読み込み表示に替わると、その時点で末尾への補正が起こり得ます。成功時に失敗表示を見ていた位置を使うのか、読み込み表示に替わった後の位置を使うのかで着地が変わります。また、先頭と末尾の両方にいる終端の空一覧では proposal の両ルールが成立します。現行 iOS は先頭を優先し、Android は 0 件からの挿入を端判定より先に処理します。  
   **推奨修正**　どの更新の直前に何を控えるかを定義し、取り直し・先頭・終端での末尾追従・通常の位置保持・範囲補正の適用順を表にしてください。再試行中に表示が縮む場合、挿入後の中身が短い場合、グループ見出しが先に現れる場合も、表示位置を測って判定できる Scenario にしてください。 [spec.md](kasane/changes/no-item-placeholder-overlaps-tall-header/specs/collection-paging/spec.md#L45) · [core/ADR-0021](kasane/decisions/core/0021-paging-position-on-replacement.md#L23) · [KsPositionKeeper.kt](android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsPositionKeeper.kt#L109) · [KsCollectionViewController.swift](ios/Sources/KsCollectionView/KsCollectionViewController.swift#L1223)

3. **Major | `specs/collection-paging/spec.md:65`、`proposal.md:39`**  
   **問題点**　項目が消える Scenario は、一般則では維持すべき位置からでも末尾へ送るよう読めます。たとえばヘッダーの途中を見ていて、項目が消えた後もその位置が有効なら、49 行目は位置保持を求め、68 行目は末尾表示を求めます。また、空の表示を差し替えていることが GIVEN に無く、既定設定では THEN の空表示は出ません。  
   **推奨修正**　末尾を越えたときに補正する規則を採るなら、更新前の位置が新しい末尾を越えることを GIVEN に加え、有効な位置を維持するケースも置いてください。高いヘッダーで常に末尾へ送る意図なら、例外として明記してください。空表示とフッターを設定した条件も明示してください。 [spec.md](kasane/changes/no-item-placeholder-overlaps-tall-header/specs/collection-paging/spec.md#L65) · [proposal.md](kasane/changes/no-item-placeholder-overlaps-tall-header/proposal.md#L39) · [core/ADR-0024](kasane/decisions/core/0024-paging-standard-displays.md#L25)

4. **Major | `specs/collection-paging/spec.md:92`**  
   **問題点**　Pull to Refresh を無条件に受け付ける SHALL が accepted の core/ADR-0023 と衝突します。0 件で最初の読み込み表示が出ていても、追加読み込み中または次ページ要求の実行中は、両 OS とも取り直しを開始しません。現行の Scenario は 0 件の表示の種類や要求の実行状態を指定しておらず、成功条件を再現できません。  
   **推奨修正**　処理が設定され、先頭にいて、既存の受付条件を満たす場合に限定してください。`Requires` に受付条件を書く場合は、範囲外で取り直しの処理が呼ばれない Scenario を各条件に対応させてください。引っ張り中の検証では、ヘッダーと表示の相対位置と、解放後の位置を個別に確認してください。 [spec.md](kasane/changes/no-item-placeholder-overlaps-tall-header/specs/collection-paging/spec.md#L90) · [core/ADR-0023](kasane/decisions/core/0023-pull-to-refresh-indicator.md#L18) · [KsCollectionView.kt](android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsCollectionView.kt#L562)

5. **Major | `proposal.md:57`、`tasks.md:13`**  
   **問題点**　Android のタスクは行を測った後の並べ方を指定していますが、proposal は測定時にも残り高さを渡して `fillMaxSize` を効かせると約束しています。探索では後から測るフッターの高さを使う案を、初回表示がずれるため却下しています。現行タスクにある行の配置変更だけでは、測定上限と初回の配置を両方満たす手順がありません。  
   **推奨修正**　固定高、残りより高い内容、`fillMaxSize` を区別し、初回の測定とフッターの再測定で何が観測できれば合格かを書いてください。その契約を満たす測定経路を Android のタスクに含めてください。 [proposal.md](kasane/changes/no-item-placeholder-overlaps-tall-header/proposal.md#L57) · [tasks.md](kasane/changes/no-item-placeholder-overlaps-tall-header/tasks.md#L13) · [exploration.md](kasane/changes/no-item-placeholder-overlaps-tall-header/exploration.md#L23)

6. **Major | `specs/collection-paging/spec.md:47`、`tasks.md:7`**  
   **問題点**　高さ変更への追従は、現行 iOS の再測定の対象より広い契約です。現行処理は表示中の補助ビューだけを測定し、表示範囲より上の枠を除外します。0 件の表示までスクロールした状態で画面外のヘッダーの高さが変わると、既存の高さ取得を使うだけでは古い高さで配置する可能性があります。現行 Scenario も、画面外からの高さ変更、フッター自身の高さ変更、ヘッダーの入力状態の維持を判定できません。  
   **推奨修正**　画面外の高さ変更をいつ反映するか、反映時にどの位置を維持するかを定義してください。画面外ヘッダーの変更と、入力済みヘッダーを保持したままフッターが伸縮するケースを結合テストに含めてください。 [spec.md](kasane/changes/no-item-placeholder-overlaps-tall-header/specs/collection-paging/spec.md#L45) · [tasks.md](kasane/changes/no-item-placeholder-overlaps-tall-header/tasks.md#L7) · [KsCollectionViewController.swift](ios/Sources/KsCollectionView/KsCollectionViewController.swift#L938)

7. **Major | `specs/collection-paging/spec.md:33`、`ui/brief.md:10`**  
   **問題点**　高いヘッダーの Scenario は表示とフッターの合計高に上限を置かず、末尾で両方の全体が同時に見えることを要求しています。合計が安全に見える高さを超える場合は実現できません。高さが足りる場合も、フッターが下端のバーの裏まで続く例では「全体が見える」の判定が曖昧です。  
   **推奨修正**　同時に全体を見せるケースは合計高と安全領域を GIVEN で限定してください。超過する場合は、スクロールを通じて表示の先頭からフッターの操作領域まで到達できることを判定基準にしてください。 [spec.md](kasane/changes/no-item-placeholder-overlaps-tall-header/specs/collection-paging/spec.md#L30) · [ui/brief.md](kasane/changes/no-item-placeholder-overlaps-tall-header/ui/brief.md#L7)

8. **Minor | `specs/collection-paging/spec.md:11`、`:94`**  
   **問題点**　表示の登録と、表示が実際に場所を取る条件の区別がありません。既存の利用契約では空の View／Composable で標準の読み込み表示を消せます。この場合も表示枠を広げる実装では、見えない表示のためにフッターが移動します。また、操作要件で `Side Effects: なし` としながら、再試行は利用側の次ページ要求を呼び、取り直しは利用側の取り直し処理を開始します。「どちらの操作も行われる」では発火先や重複呼び出しを検出できません。  
   **推奨修正**　空の差し替えがフッターの位置に与える効果を明記してください。操作要件は、ジェスチャーやタップが届く契約と、既存の処理へ委譲する契約の境界を明示し、次ページ要求と取り直しの呼び出し先・回数を Scenario で確認してください。委譲まで要件に含めるなら、利用側への要求を `Side Effects` に記載してください。 [spec.md](kasane/changes/no-item-placeholder-overlaps-tall-header/specs/collection-paging/spec.md#L90) · [collection-paging.md](kasane/concepts/core/core-model/collection-paging.md#L141) · [KsCollectionView.kt](android/kscollectionview/src/main/kotlin/jp/kamusoft/kscollectionview/KsCollectionView.kt#L505)

静的レビューのみ実施しました。ビルド・テストの実行やファイルの変更はありません。

## 突き合わせ結果

突き合わせの相手は提案の自己レビュー。どれも提案の書き方の穴で、オーナー決定と core/ADR-0039 の内側で決められるため、未決にはしない。

| # | 採否 | 扱い |
|---|---|---|
| 1 | 採用 (一部) | 片側だけの Scenario に、反対側の境目が安全領域と `contentPadding` の大きいほうであることを足した。フッターを揃える端は brief を「下の `contentPadding` が無いとき」と限定した。左右の余白で狭めない点は、測定の幅を一覧の幅にすれば Android でも満たせるため、変えない |
| 2 | 採用 | 「今の位置」を、その差し替えを反映する直前の位置と定めた。適用する順 (取り直し中 → 先頭 → 終端で末尾 → 位置を保つ → 範囲に収める) を proposal の表に書いた |
| 3 | 採用 | 項目が無くなる Scenario を、前の位置が新しい末尾を越える場合と越えない場合に分け、空の表示を差し替えた一覧であることを書いた |
| 4 | 採用 | Pull to Refresh は「既存の受付条件のもとで」と限定した。受付条件は core/ADR-0023 のまま変えない |
| 5 | 採用 | 残りの高さを測定の上限に使うことと、最初の表示からずれないことを tasks 2.2 に書いた |
| 6 | 採用 (一部) | フッターの高さの変化を Scenario に足した。画面の外にあるヘッダーの高さは、項目がある一覧と同じく、表示範囲に入ったときに測り直す (この変更で変えない) と proposal に書いた |
| 7 | 採用 | 「全体が見える」を、合計が見えている範囲に収まる場合に限り、収まらない場合はスクロールで順に見えることとした |
| 8 | 採用 | 中身の無い View / Composable への差し替えも「出す表示」として扱い、場所を取ると決めた。再試行・取り直しは既存の処理を呼ぶだけであることを Side Effects に書いた |

採用 8 (うち一部 2) / 降格 0 / 未解決 0
