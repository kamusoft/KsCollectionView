import SwiftUI

// グループの見出しとルートのヘッダー / フッターの中身を枠に置き、中身の高さが変わったことを知らせるレイアウト。
//
// 補助ビューは、中身の大きさが変わっても自分では測り直されない。中身の内側の状態 (`@State` など) だけが
// 変わると一覧の更新も届かないため、高さの変化をここで拾って枠を測り直させる。
//
// 中身は自然な高さのまま枠の上端に置く。置き方は行の中身 (`KsRowContentPlacement`) と同じで、枠の高さが
// 中身の変化に追いつくまでの間も、中身を切り詰めず、上へはみ出させない。
//
// 枠の高さが中身と合っている間の見え方は、`UIHostingConfiguration` に中身を直接渡したときと同じにする。
// 2 つ以上の View は標準の間隔で縦に並べ、中身が無いときは既定の大きさを返す。
internal struct KsSupplementaryPlacement: Layout {
    struct Cache {
        var stack: AnyLayout.Cache
        // 最後に置いたときの中身の高さ。中身が変わっても持ち越して、置き直すときに比べる。
        var placedHeight: CGFloat?
    }

    // 中身の高さが変わったときに、レイアウトの途中を避けて次の実行機会に呼ぶ。
    let onHeightChange: @MainActor @Sendable () -> Void

    private let stack = AnyLayout(VStackLayout())

    init(onHeightChange: @escaping @MainActor @Sendable () -> Void) {
        self.onHeightChange = onHeightChange
    }

    func makeCache(subviews: Subviews) -> Cache {
        Cache(stack: stack.makeCache(subviews: subviews))
    }

    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        stack.updateCache(&cache.stack, subviews: subviews)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let natural = naturalSize(width: proposal.width, subviews: subviews, cache: &cache)
        return KsRowContentPlacement.resolvedSize(proposal: proposal, natural: natural)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let natural = naturalSize(width: bounds.width, subviews: subviews, cache: &cache)
        stack.placeSubviews(
            in: CGRect(
                origin: KsRowContentPlacement.contentOrigin(in: bounds, naturalWidth: natural.width),
                size: natural
            ),
            proposal: ProposedViewSize(width: bounds.width, height: nil),
            subviews: subviews,
            cache: &cache.stack
        )
        let previous = cache.placedHeight
        cache.placedHeight = natural.height
        guard let previous, previous != natural.height else { return }
        let onHeightChange = onHeightChange
        DispatchQueue.main.async { onHeightChange() }
    }

    // 幅だけを渡したときの中身の大きさ。
    private func naturalSize(width: CGFloat?, subviews: Subviews, cache: inout Cache) -> CGSize {
        let proposal = ProposedViewSize(width: width, height: nil)
        guard !subviews.isEmpty else { return proposal.replacingUnspecifiedDimensions() }
        return stack.sizeThatFits(proposal: proposal, subviews: subviews, cache: &cache.stack)
    }
}
