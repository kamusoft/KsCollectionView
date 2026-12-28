import UIKit

// エンジンが使う compositional layout。項目の配置は compositional layout に任せ、次の 3 つだけを足す。
//
// 1. 塊に割れたグループの見出しを、グループ全体で 1 つの見出しとして固定する (ios/ADR-0010)。
//    compositional layout の固定はセクション (内部の塊) 単位で、そのままでは塊の境目で見出しが
//    押し出されて差し替わる。全塊に同じ見出しを固定の形で付けたうえで、返す見出しの属性を複製して
//    位置・横位置と幅・透明度を書き換える。書き換えるのは見出しを固定する構成のときだけ。
//    一覧が画面上端の安全領域 (ステータスバー・ナビゲーションバー) に重なって置かれたときは、
//    固定する位置を安全領域の境目 (バーのすぐ下) にする。行とルートのヘッダーは安全領域に
//    被ったまま流れ、安全領域に合わせるのは固定中の見出しだけである (core/ADR-0017)。
// 2. 配列の差し替えで、端を表示中の端へ項目が入ったときに表示範囲をその端へ留める (core/ADR-0018)。
//    差分の適用のアニメーションの中で表示範囲も一緒に動くよう、更新のアニメーションの中で表示位置を動かす。
//    更新の後の位置を問い合わせる `targetContentOffset(forProposedContentOffset:)` の戻り値は、
//    差分の適用では使われない。
// 3. 項目が 0 件のときのページングの表示の場所を、ルートのヘッダーとフッターの間に空ける (core/ADR-0039)。
//    項目の無いセクションの余白は場所を取らないため、フッターの枠の位置と内容の長さを書き換えて空ける。
internal final class KsCompositionalLayout: UICollectionViewCompositionalLayout {
    // 見出しを固定する構成のときに書き換えの材料を返す。固定しないときは nil を返す。
    var groupHeaderPinning: (() -> KsGroupHeaderPinning?)?

    // 次の更新の後に表示範囲を留める端を返す。差分を適用する間だけ設定する。新しく見える項目が測られてから
    // 決められるよう、更新のアニメーションの中で呼ぶ。
    var edgeToKeepAfterUpdate: (() -> KsContentEdge?)?

    // 引っ張って始めた取り直しの間に、一覧が上端へ足している余白 (上端の安全領域の分)。固定する位置は
    // この余白の分だけ下がった表示範囲の上端を基準にするため、安全領域と二重に数えないよう差し引く。
    var refreshExtraTopInset: CGFloat = 0

    // 見せない項目。並べ替えで置かずに終え、持ち上げた項目が元の位置へ戻る動きの間だけ、元の位置のセルを隠す。
    var hiddenItemIndexPath: IndexPath?

    // 項目が 0 件のときのページングの表示のために、ルートのヘッダーとフッターの間に空ける高さ。項目がある間は 0。
    // 差分の適用と同時に変えるときは直接書き換え、それ以外は `updateEmptyDisplayHeight(_:)` で変える。
    var emptyDisplayHeight: CGFloat = 0

    // 空ける高さを変え、フッターの位置と内容の長さを求め直させる。
    //
    // 全体を無効化すると、ルートのヘッダー / フッターの枠が推定の高さに戻り、下へスクロールした位置が先頭へ飛ぶ。
    // 表示範囲の変化に使う無効化の内容を渡して、測った高さを保ったまま位置だけを求め直させる。
    func updateEmptyDisplayHeight(_ height: CGFloat) {
        guard emptyDisplayHeight != height else { return }
        emptyDisplayHeight = height
        guard let collectionView else { return }
        invalidateLayout(with: invalidationContext(forBoundsChange: collectionView.bounds))
    }

    override var collectionViewContentSize: CGSize {
        var size = super.collectionViewContentSize
        size.height += emptyDisplayHeight
        return size
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard emptyDisplayHeight > 0 else { return itemAndHeaderAdjustedAttributes(in: rect) }
        // フッターは空けた高さの分だけ下にあるため、範囲に入るかを動かした後の位置で決め直す。
        var attributes = itemAndHeaderAdjustedAttributes(in: rect)?.filter {
            $0.representedElementKind != KsSupplementaryKind.rootFooter
        } ?? []
        if let footer = layoutAttributesForSupplementaryView(
            ofKind: KsSupplementaryKind.rootFooter,
            at: IndexPath(index: 0)
        ), footer.frame.intersects(rect) {
            attributes.append(footer)
        }
        return attributes
    }

    private func itemAndHeaderAdjustedAttributes(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let attributes = super.layoutAttributesForElements(in: rect) else { return nil }
        let pinning = groupHeaderPinning?()
        guard pinning != nil || hiddenItemIndexPath != nil else { return attributes }
        return attributes.map { original in
            if original.representedElementCategory == .cell {
                return hidingIfNeeded(original)
            }
            guard let pinning, original.representedElementKind == KsSupplementaryKind.groupHeader else { return original }
            return pinnedGroupHeaderAttributes(from: original, pinning: pinning)
        }
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        super.layoutAttributesForItem(at: indexPath).map(hidingIfNeeded)
    }

    // 見せない項目なら、透明にした複製を返す。キャッシュされた属性は書き換えない。
    private func hidingIfNeeded(_ original: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        guard
            original.indexPath == hiddenItemIndexPath,
            let hidden = original.copy() as? UICollectionViewLayoutAttributes
        else {
            return original
        }
        hidden.alpha = 0
        return hidden
    }

    override func layoutAttributesForSupplementaryView(
        ofKind elementKind: String,
        at indexPath: IndexPath
    ) -> UICollectionViewLayoutAttributes? {
        let original = super.layoutAttributesForSupplementaryView(ofKind: elementKind, at: indexPath)
        if elementKind == KsSupplementaryKind.rootFooter, emptyDisplayHeight > 0 {
            guard let shifted = original?.copy() as? UICollectionViewLayoutAttributes else { return original }
            shifted.frame.origin.y += emptyDisplayHeight
            return shifted
        }
        guard
            let original,
            elementKind == KsSupplementaryKind.groupHeader,
            let pinning = groupHeaderPinning?()
        else {
            return original
        }
        return pinnedGroupHeaderAttributes(from: original, pinning: pinning)
    }

    // 差分の適用のアニメーションの中で呼ばれる。ここで表示位置を動かすと、項目の挿入・削除と
    // 同じアニメーションで表示範囲が動く (core/ADR-0018)。
    override func finalizeCollectionViewUpdates() {
        super.finalizeCollectionViewUpdates()
        guard let edge = edgeToKeepAfterUpdate?(), let collectionView else { return }
        let insets = collectionView.adjustedContentInset
        let top = -insets.top
        let target: CGFloat
        switch edge {
        case .top:
            target = top
        case .bottom:
            target = max(top, collectionViewContentSize.height + insets.bottom - collectionView.bounds.height)
        }
        guard abs(collectionView.contentOffset.y - target) >= 0.5 else { return }
        collectionView.contentOffset = CGPoint(x: collectionView.contentOffset.x, y: target)
        if edge == .bottom {
            moveVisiblePinnedGroupHeaders(in: collectionView)
        }
    }

    // 表示位置を動かした分だけ、見えている固定の見出しも同じアニメーションの中で動かす。
    //
    // 固定する位置は表示位置から決まるが、UIKit が見出しを置き直すのは次のレイアウトで、そのときに付く動きは、
    // ここで表示位置に付く動きと長さも加速も違うことがある (iOS 27)。揃えないと、動きの間、固定中の見出しが
    // 止まる位置から外れて描かれる。高さは次のレイアウトに任せ、上端だけを合わせる。
    private func moveVisiblePinnedGroupHeaders(in collectionView: UICollectionView) {
        guard groupHeaderPinning?() != nil else { return }
        let kind = KsSupplementaryKind.groupHeader
        for indexPath in collectionView.indexPathsForVisibleSupplementaryElements(ofKind: kind) {
            guard
                let header = collectionView.supplementaryView(forElementKind: kind, at: indexPath),
                let attributes = layoutAttributesForSupplementaryView(ofKind: kind, at: indexPath)
            else {
                continue
            }
            header.center.y += attributes.frame.minY - header.frame.minY
        }
    }

    // ドラッグ & ドロップで置く先の隙間が動いたときに、隙間の位置を受け取る。UIKit は隙間を動かすたびに
    // 動いた先の位置を渡してこのレイアウトを無効化するため、ここで見えている隙間の位置を知る。
    var onInteractivelyMovingTargetChange: (([IndexPath]) -> Void)?

    override func invalidationContext(
        forInteractivelyMovingItems targetIndexPaths: [IndexPath],
        withTargetPosition targetPosition: CGPoint,
        previousIndexPaths: [IndexPath],
        previousPosition: CGPoint
    ) -> UICollectionViewLayoutInvalidationContext {
        let context = super.invalidationContext(
            forInteractivelyMovingItems: targetIndexPaths,
            withTargetPosition: targetPosition,
            previousIndexPaths: previousIndexPaths,
            previousPosition: previousPosition
        )
        if !targetIndexPaths.isEmpty {
            onInteractivelyMovingTargetChange?(targetIndexPaths)
        }
        return context
    }

    // 固定中のグループの見出しを置く上端の位置 (内容の座標)。表示範囲の上端に、上端の安全領域に
    // 重なる分を足した位置 (core/ADR-0017)。`contentInsetAdjustmentBehavior = .never` のため、安全領域は
    // `adjustedContentInset` に入らず `safeAreaInsets` からだけ得られる。
    func pinnedGroupHeaderTop(in collectionView: UICollectionView) -> CGFloat {
        collectionView.contentOffset.y
            + collectionView.adjustedContentInset.top
            + max(0, collectionView.safeAreaInsets.top - refreshExtraTopInset)
    }

    // 書き換える前の見出しの属性。固定したときの位置の計算と、固定中の見出しの高さを知るために使う。
    // 固定する見出しでも、高さと横位置は compositional layout が決めた値のままである。
    func unadjustedGroupHeaderAttributes(section: Int) -> UICollectionViewLayoutAttributes? {
        super.layoutAttributesForSupplementaryView(
            ofKind: KsSupplementaryKind.groupHeader,
            at: IndexPath(item: 0, section: section)
        )
    }

    // グループの見出しの枠の高さを変える。
    //
    // 自己サイズの結果を伝える経路で渡し、表示位置を動かさずに下の行を動かす。見出しを名指しで無効化すると、枠が
    // いったん推定の高さに戻り、その差の分だけ表示位置が動く。固定しない見出しと表示範囲の外の見出しでは、
    // UIKit と同じ順に `shouldInvalidateLayout` へ先に渡さないと、新しい高さが使われない。
    func setGroupHeaderHeight(_ height: CGFloat, section: Int, contentOffsetAdjustment: CGFloat = 0) {
        guard
            let original = unadjustedGroupHeaderAttributes(section: section),
            let preferred = original.copy() as? UICollectionViewLayoutAttributes
        else {
            return
        }
        preferred.size.height = height
        guard shouldInvalidateLayout(forPreferredLayoutAttributes: preferred, withOriginalAttributes: original) else { return }
        let context = invalidationContext(forPreferredLayoutAttributes: preferred, withOriginalAttributes: original)
        context.contentOffsetAdjustment.y += contentOffsetAdjustment
        invalidateLayout(with: context)
    }

    // グループ全体で 1 つの見出しとして固定した属性を作る。キャッシュされた属性を書き換えないよう複製する。
    //
    // - 位置: グループの見出しの本来の位置と固定する上端 (`pinnedGroupHeaderTop(in:)`) の大きい方。
    //   ただしグループの最後の行の下端から見出しの高さを引いた位置まで (そこからは次のグループの
    //   見出しに押し上げられる)。行の下端は行の中でいちばん背の高い項目の下端で、グリッドでは最後の項目が
    //   同じ行の他の項目より背が低いことがあるため、最後の項目の下端では足りない
    // - 横位置と幅: グループの先頭の塊の見出しに揃える。場所を取らない見出しは塊の左右の内側余白を
    //   無視した位置に置かれるため、揃えないと塊の境目で横にずれる
    // - 透明度: 表示範囲の上端を含む塊の見出しだけを見せ (1)、他の塊の見出しは消す (0)。見せる見出しは
    //   押し上げられている間も 1 のままにする。compositional layout は押し出される固定見出しを透明度で
    //   薄めるが、薄めると押し上げの後半で上端に見出しの無い帯ができる
    private func pinnedGroupHeaderAttributes(
        from original: UICollectionViewLayoutAttributes,
        pinning: KsGroupHeaderPinning
    ) -> UICollectionViewLayoutAttributes {
        let section = original.indexPath.section
        guard
            let collectionView,
            let group = pinning.chunkTable.group(containingSection: section),
            !group.sectionRange.isEmpty,
            let lastChunk = pinning.chunkTable.chunk(at: group.sectionRange.upperBound - 1),
            lastChunk.itemCount > 0,
            let leading = section == group.sectionRange.lowerBound
                ? original
                : unadjustedGroupHeaderAttributes(section: group.sectionRange.lowerBound),
            let firstItem = layoutAttributesForItem(at: IndexPath(item: 0, section: group.sectionRange.lowerBound)),
            let lastItem = layoutAttributesForItem(
                at: IndexPath(item: lastChunk.itemCount - 1, section: group.sectionRange.upperBound - 1)
            ),
            let adjusted = original.copy() as? UICollectionViewLayoutAttributes
        else {
            return original
        }

        // 見出しはグループの先頭の塊の上端の内側余白 (見出しの下の間隔) の外側に、先頭の塊の見出しの
        // 高さで場所を取る。見出しの高さは塊ごとに表示されたときに決まるため、押し上げの位置には
        // この見出し自身の高さを使う。
        let groupTop = firstItem.frame.minY - pinning.headerItemSpacing - leading.frame.height
        let groupBottom = lastRowBottom(
            endingWith: lastItem,
            section: group.sectionRange.upperBound - 1
        )
        let pinnedTop = max(pinnedGroupHeaderTop(in: collectionView), groupTop)
        adjusted.frame = CGRect(
            x: leading.frame.minX,
            y: min(pinnedTop, groupBottom - adjusted.frame.height),
            width: leading.frame.width,
            height: adjusted.frame.height
        )
        let owner = owningSection(of: group, at: pinnedTop, pinning: pinning)
        adjusted.alpha = section == owner ? 1 : 0
        return adjusted
    }

    // 塊の最後の行の下端。最後の項目から前へ、同じ行に並ぶ項目 (上端が揃う項目) をたどり、
    // その中でいちばん下の下端を返す。list では最後の項目の下端と同じになる。塊に割れたグループの
    // 見出しは、グループの最後の塊のこの位置を下端として押し上げられる (ios/ADR-0010)。
    private func lastRowBottom(endingWith lastItem: UICollectionViewLayoutAttributes, section: Int) -> CGFloat {
        var bottom = lastItem.frame.maxY
        var item = lastItem.indexPath.item - 1
        while item >= 0,
              let attributes = layoutAttributesForItem(at: IndexPath(item: item, section: section)),
              abs(attributes.frame.minY - lastItem.frame.minY) < 0.5 {
            bottom = max(bottom, attributes.frame.maxY)
            item -= 1
        }
        return bottom
    }

    // グループの塊のうち、指定した位置 (固定中の見出しの上端) を含む塊のセクションの番号。
    // 塊の上端は先頭の項目の上端から上端の内側余白 (2 つめ以降の塊では行間) を引いた位置で、
    // 位置がどの塊の上端よりも上ならグループの先頭の塊とする。
    private func owningSection(
        of group: KsGroupInfo,
        at position: CGFloat,
        pinning: KsGroupHeaderPinning
    ) -> Int {
        var owner = group.sectionRange.lowerBound
        for section in group.sectionRange.dropFirst() {
            guard let firstItem = layoutAttributesForItem(at: IndexPath(item: 0, section: section)) else {
                continue
            }
            guard firstItem.frame.minY - pinning.rowSpacing <= position else { break }
            owner = section
        }
        return owner
    }
}
