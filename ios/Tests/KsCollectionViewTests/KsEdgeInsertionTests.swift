#if canImport(UIKit)
import SwiftUI
import XCTest
@_spi(KsMeasurement) @testable import KsCollectionView

/// 端を表示中の端への挿入で、表示範囲がその端に留まり、挿入した項目が表示範囲の中に現れることを
/// エンジンの実レイアウトで確かめる (list / グリッド、グループの有無、ルートのフッターの有無)。
@MainActor
final class KsEdgeInsertionTests: XCTestCase {
    private struct Row: Identifiable, Equatable {
        let id: Int
        let group: String
    }

    // 表示の形。挿入の位置と留まる端の判定はどの形でも同じになる。
    private struct Shape: CustomStringConvertible {
        let layout: KsCollectionLayout
        let grouped: Bool
        let footer: Bool

        var description: String {
            "\(layout.kind == .list ? "list" : "grid") / グループ \(grouped) / フッター \(footer)"
        }
    }

    private static let rowHeight: CGFloat = 44
    private static let size = CGSize(width: 390, height: 844)
    private static let shapes: [Shape] = [
        Shape(layout: .list(rowSpacing: 4), grouped: false, footer: false),
        Shape(layout: .grid(columns: .fixed(2), rowSpacing: 4, columnSpacing: 4), grouped: false, footer: false),
        Shape(layout: .list(rowSpacing: 4, groupSpacing: 12, headerItemSpacing: 6), grouped: true, footer: false),
        Shape(
            layout: .grid(columns: .fixed(2), rowSpacing: 4, columnSpacing: 4, groupSpacing: 12, headerItemSpacing: 6),
            grouped: true,
            footer: false
        ),
        Shape(layout: .list(rowSpacing: 4), grouped: false, footer: true),
        Shape(layout: .grid(columns: .fixed(2), rowSpacing: 4, columnSpacing: 4), grouped: true, footer: true),
    ]

    func testいちばん上での先頭への挿入は先頭に留まり挿入した項目が表示範囲に現れる() async {
        for shape in Self.shapes {
            var rows = makeRows()
            let controller = KsCollectionViewController(configuration: makeConfiguration(rows: rows, shape: shape))
            let window = show(controller)
            defer { window.isHidden = true }
            await waitForItems(rows.count, in: controller)
            await settleLayout(in: controller)
            let top = -controller.collectionView.adjustedContentInset.top
            XCTAssertEqual(controller.collectionView.contentOffset.y, top, accuracy: 0.5, "\(shape)")

            rows.insert(Row(id: 1_000, group: rows[0].group), at: 0)
            controller.update(configuration: makeConfiguration(rows: rows, shape: shape))
            XCTAssertEqual(
                controller.collectionView.contentOffset.y,
                top,
                accuracy: 0.5,
                "挿入の適用で先頭から動いています (\(shape))"
            )

            await waitForItems(rows.count, in: controller)
            await settleLayout(in: controller)
            XCTAssertEqual(controller.collectionView.contentOffset.y, top, accuracy: 0.5, "先頭に留まっていません (\(shape))")
            XCTAssertEqual(controller.appliedItemIdentifiers.first, AnyHashable(1_000))
            assertVisible(offset: 0, in: controller, label: "先頭に挿入した項目 (\(shape))")
        }
    }

    func testいちばん下での末尾への挿入は末尾に留まり挿入した項目が表示範囲に現れる() async {
        for shape in Self.shapes {
            var rows = makeRows()
            let controller = KsCollectionViewController(configuration: makeConfiguration(rows: rows, shape: shape))
            let window = show(controller)
            defer { window.isHidden = true }
            await waitForItems(rows.count, in: controller)
            await scrollToBottom(in: controller)

            rows.append(Row(id: 1_000, group: rows[rows.count - 1].group))
            controller.update(configuration: makeConfiguration(rows: rows, shape: shape))
            // 表示範囲は差分の適用の中で (適用の後に改めて送るのではなく) 新しい末尾へ動く。
            XCTAssertEqual(
                controller.collectionView.contentOffset.y,
                bottomOffset(in: controller),
                accuracy: 0.5,
                "差分の適用で末尾へ留まっていません (\(shape))"
            )

            await waitForItems(rows.count, in: controller)
            await settleLayout(in: controller)
            XCTAssertEqual(
                controller.collectionView.contentOffset.y,
                bottomOffset(in: controller),
                accuracy: 1,
                "末尾に留まっていません (\(shape))"
            )
            assertVisible(offset: rows.count - 1, in: controller, label: "末尾に挿入した項目 (\(shape))")
            if shape.footer {
                // フッターの下端まで表示したまま、挿入した項目はフッターの前に現れる。
                let bounds = controller.collectionView.bounds
                let footer = (controller.collectionView.collectionViewLayout.layoutAttributesForElements(in: bounds) ?? [])
                    .first { $0.representedElementKind == KsSupplementaryKind.rootFooter }
                XCTAssertEqual(footer?.frame.maxY ?? 0, bounds.maxY, accuracy: 1, "フッターの下端が表示範囲の下端にありません")
                if let footer, let last = itemFrame(offset: rows.count - 1, in: controller) {
                    XCTAssertLessThanOrEqual(last.maxY, footer.frame.minY + 0.5, "挿入した項目がフッターの前にありません")
                }
            }
        }
    }

    // フッターと新しく見える行の高さは、末尾への挿入の後に初めて決まるものがある。推定の高さで数えた末尾ではなく、
    // 高さが決まった後の末尾に、挿入と同じ更新の中で合わせる。
    func test高さが後から決まる更新でも末尾への挿入は新しい末尾に1つの動きで留まる() async {
        for change in EndChange.all {
            var rows = (0..<50).map { KsPagingRow(id: $0) }
            let controller = KsCollectionViewController(configuration: makeConfiguration(rows: rows, change: change, updated: false))
            let window = show(controller)
            defer { window.isHidden = true }
            await KsPagingTestSupport.waitForItems(rows.count, in: controller)
            await KsPagingTestSupport.scrollToBottom(controller)
            let collectionView = controller.collectionView!
            let previousPositions = Dictionary(uniqueKeysWithValues: drawnSpans(in: collectionView).map { ($0.offset, $0.minY) })
            let previousCells = Set(collectionView.visibleCells)

            rows += (50..<(50 + change.addedCount)).map { KsPagingRow(id: $0) }
            controller.update(configuration: makeConfiguration(rows: rows, change: change, updated: true))
            XCTAssertEqual(
                collectionView.contentOffset.y,
                KsPagingTestSupport.bottomOffset(in: controller),
                accuracy: 0.5,
                "更新の中で新しい末尾に合っていません (\(change.name))"
            )
            // 新しいセルの中身と区切り線は、大きさ 0 から広がらず、初めから置き場にある。
            let growingParts = collectionView.visibleCells
                .filter { !previousCells.contains($0) }
                .flatMap(\.subviews)
                .filter { part in
                    // 推定の高さへ戻る動きと実際の高さへ伸びる動きが打ち消し合う組は、広がって見えない。
                    let sizes = animationStarts(of: part, keyPath: "bounds.size").map(\.cgSizeValue)
                    return abs(sizes.map(\.width).reduce(0, +)) > 0.5 || abs(sizes.map(\.height).reduce(0, +)) > 0.5
                }
            XCTAssertTrue(growingParts.isEmpty, "新しいセルの中身が広がりながら現れます (\(change.name))")
            // 組み直したフッターの中身も、横から滑り込まない。
            let footerParts = KsPagingTestSupport.rootFooterView(in: controller)?.subviews ?? []
            let slide = footerParts.flatMap { animationStarts(of: $0, keyPath: "position") }.map(\.cgPointValue.x).reduce(0, +)
            XCTAssertEqual(slide, 0, accuracy: 0.5, "フッターの中身が横から現れます (\(change.name))")

            // 動いている間も、行への操作が一覧に止められない。iOS 17 では差分のアニメーション自体が行の中身への操作を
            // 受けないため、行に届くことまでを見る。
            if let cell = collectionView.visibleCells.first(where: { collectionView.bounds.contains($0.frame) }) {
                let touched = window.hitTest(cell.convert(CGPoint(x: cell.bounds.midX, y: cell.bounds.midY), to: window), with: nil)
                XCTAssertFalse(touched == nil || touched === collectionView, "行に触れません (\(change.name))")
            } else {
                XCTFail("表示範囲に収まる行がありません (\(change.name))")
            }
            // 前からある行は、更新の前に見えていた所から動き始める。足した行も含めて、行どうしは動きの始めにも重ならない。
            CATransaction.flush()
            let spans = drawnSpans(in: collectionView)
            for span in spans {
                guard let previous = previousPositions[span.offset] else { continue }
                XCTAssertEqual(span.minY, previous, accuracy: 4, "\(span.offset) 番の行が飛んでいます (\(change.name))")
            }
            for (upper, lower) in zip(spans, spans.dropFirst()) {
                XCTAssertLessThan(upper.maxY - lower.minY, 2, "\(upper.offset) 番と \(lower.offset) 番の行が重なっています (\(change.name))")
            }
            if change.pinnedHeader {
                await assertPinnedHeaderStaysWhileMoving(in: controller)
            }

            await KsPagingTestSupport.waitForItems(rows.count, in: controller)
            await KsPagingTestSupport.settleLayout(controller)
            XCTAssertEqual(
                collectionView.contentOffset.y,
                KsPagingTestSupport.bottomOffset(in: controller),
                accuracy: 0.5,
                "末尾に留まっていません (\(change.name))"
            )
        }
    }

    // adaptive の列数は余白でも変わる。列数が変わると塊の件数も変わりうるが、末尾への挿入で末尾に留まるのは同じ。
    // 列数は、左右の安全領域を除いた幅で決まる。安全領域の分も数えると、この条件では列数が変わらないように見える。
    func test余白で列数が変わる更新でも末尾への挿入は新しい末尾に着く() async {
        func configuration(count: Int, sidePadding: CGFloat) -> KsCollectionConfiguration<KsPagingRow> {
            KsCollectionView(
                (0..<count).map { KsPagingRow(id: $0) },
                layout: .grid(columns: .adaptive(minItemWidth: 100)),
                contentPadding: EdgeInsets(top: 0, leading: sidePadding, bottom: 0, trailing: sidePadding)
            ) { row in
                KsPagingFixedView(text: "\(row.id)", height: Self.rowHeight)
            }
            .configuration
        }
        let controller = KsCollectionViewController(configuration: configuration(count: 60, sidePadding: 0))
        controller.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 40, bottom: 0, right: 40)
        let window = show(controller)
        defer { window.isHidden = true }
        await KsPagingTestSupport.waitForItems(60, in: controller)
        await KsPagingTestSupport.scrollToBottom(controller)

        controller.update(configuration: configuration(count: 63, sidePadding: 30))
        await KsPagingTestSupport.waitForItems(63, in: controller)
        await KsPagingTestSupport.settleLayout(controller)

        XCTAssertEqual(
            controller.collectionView.contentOffset.y,
            KsPagingTestSupport.bottomOffset(in: controller),
            accuracy: 3,
            "末尾に留まっていません"
        )
    }

    // 余白の変化で画面へ近づく行も、同じ更新で消えるなら、新しいテンプレートで作らない。新しい状態を項目の ID で引く
    // テンプレートは、消えた項目を扱えない。
    func test余白と項目の削除が重なる末尾への挿入では消える項目でテンプレートを呼ばない() async {
        func configuration(
            ids: [Int],
            bottomPadding: CGFloat,
            onTemplate: @escaping (Int) -> Void
        ) -> KsCollectionConfiguration<KsPagingRow> {
            KsCollectionView(
                ids.map { KsPagingRow(id: $0) },
                contentPadding: EdgeInsets(top: 0, leading: 0, bottom: bottomPadding, trailing: 0)
            ) { row in
                let _ = onTemplate(row.id)
                KsPagingFixedView(text: "\(row.id)", height: Self.rowHeight)
            }
            .configuration
        }
        let controller = KsCollectionViewController(
            configuration: configuration(ids: Array(0..<50), bottomPadding: 300, onTemplate: { _ in })
        )
        let window = show(controller)
        defer { window.isHidden = true }
        await KsPagingTestSupport.waitForItems(50, in: controller)
        await KsPagingTestSupport.scrollToBottom(controller)
        let firstVisible = controller.collectionView.indexPathsForVisibleItems.map(\.item).min() ?? 0
        let removed = (firstVisible - 5)..<firstVisible

        var calledIDs: Set<Int> = []
        controller.update(
            configuration: configuration(
                ids: (0..<53).filter { !removed.contains($0) },
                bottomPadding: 0,
                onTemplate: { calledIDs.insert($0) }
            )
        )

        XCTAssertFalse(calledIDs.isEmpty, "前提: 新しいテンプレートで行を作っている")
        XCTAssertTrue(calledIDs.isDisjoint(with: removed), "消える項目でテンプレートを呼びました: \(calledIDs.intersection(removed).sorted())")
    }

    // 端を表示していないときの末尾への挿入は、表示範囲を動かさない (既定の位置の保ち方のまま)。
    func test端を表示していないときの末尾への挿入では表示範囲を動かさない() async {
        let shape = Self.shapes[0]
        var rows = makeRows()
        let controller = KsCollectionViewController(configuration: makeConfiguration(rows: rows, shape: shape))
        let window = show(controller)
        defer { window.isHidden = true }
        await waitForItems(rows.count, in: controller)
        await settleLayout(in: controller)
        controller.collectionView.setContentOffset(CGPoint(x: 0, y: 600), animated: false)
        controller.collectionView.layoutIfNeeded()

        rows.append(Row(id: 1_000, group: rows[rows.count - 1].group))
        controller.update(configuration: makeConfiguration(rows: rows, shape: shape))
        await waitForItems(rows.count, in: controller)
        await settleLayout(in: controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 600, accuracy: 0.5, "表示範囲が動いています")
    }

    // 全体が収まる一覧 (先頭と末尾の両方を表示中) の末尾へ、1 画面に収まらない分を足すと、先頭のままにする。
    // 足した行の高さは前からある行と違うことがあるため、件数だけでは収まるかを決められない場合も並べる。
    func test全体が収まる一覧の末尾へ1画面を超えて足すと先頭のままになる() async {
        for append in ShortListAppend.overflowing {
            let (controller, window) = await showShortList(append)
            defer { window.isHidden = true }
            let top = -controller.collectionView.adjustedContentInset.top

            controller.update(configuration: makeConfiguration(append, updated: true))
            XCTAssertEqual(controller.collectionView.contentOffset.y, top, accuracy: 0.5, "更新の中で動いています (\(append.name))")
            XCTAssertTrue(
                animationStarts(of: controller.collectionView, keyPath: "bounds.origin").allSatisfy { $0.cgPointValue.y == 0 },
                "表示位置の動きが付いています (\(append.name))"
            )
            await KsPagingTestSupport.waitForItems(append.updated.count, in: controller)
            await KsPagingTestSupport.settleLayout(controller)
            XCTAssertEqual(controller.collectionView.contentOffset.y, top, accuracy: 0.5, "先頭にありません (\(append.name))")
            XCTAssertGreaterThan(KsPagingTestSupport.bottomOffset(in: controller), top + 1, "前提: 画面からあふれる (\(append.name))")
        }
    }

    // 足した分が 1 画面に収まるなら、画面からあふれても末尾に留めて、足した項目を見せる。
    func test全体が収まる一覧の末尾へ1画面に収まる分を足すと末尾に留まる() async {
        for append in ShortListAppend.fitting {
            let (controller, window) = await showShortList(append)
            defer { window.isHidden = true }

            controller.update(configuration: makeConfiguration(append, updated: true))
            XCTAssertEqual(
                controller.collectionView.contentOffset.y,
                KsPagingTestSupport.bottomOffset(in: controller),
                accuracy: 0.5,
                "更新の中で新しい末尾に合っていません (\(append.name))"
            )
            await KsPagingTestSupport.waitForItems(append.updated.count, in: controller)
            await KsPagingTestSupport.settleLayout(controller)
            let bottom = KsPagingTestSupport.bottomOffset(in: controller)
            XCTAssertGreaterThan(bottom, 1, "前提: 画面からあふれる (\(append.name))")
            XCTAssertEqual(controller.collectionView.contentOffset.y, bottom, accuracy: 0.5, "末尾に留まっていません (\(append.name))")
            let firstAdded = KsPagingTestSupport.itemFrame(offset: append.initial.count, in: controller)
            XCTAssertGreaterThanOrEqual(firstAdded?.minY ?? 0, bottom - 0.5, "足した項目がすべて見えていません (\(append.name))")
        }
    }

    // 短い状態から 1 件ずつ増える一覧は、画面からあふれた回もその後も末尾を追い続ける。
    func test全体が収まる一覧へ1件ずつ足すとあふれた後も末尾を追い続ける() async {
        var append = ShortListAppend(name: "1 件ずつ", initial: Array(repeating: 100, count: 7), added: [])
        let (controller, window) = await showShortList(append)
        defer { window.isHidden = true }
        for _ in 0..<4 {
            append.added.append(100)
            controller.update(configuration: makeConfiguration(append, updated: true))
            await KsPagingTestSupport.waitForItems(append.updated.count, in: controller)
            await KsPagingTestSupport.settleLayout(controller)
            XCTAssertEqual(
                controller.collectionView.contentOffset.y,
                KsPagingTestSupport.bottomOffset(in: controller),
                accuracy: 0.5,
                "\(append.updated.count) 件で末尾を追っていません"
            )
        }
        XCTAssertGreaterThan(controller.collectionView.contentOffset.y, 200, "前提: 画面からあふれた後も足している")
    }

    // 先頭と末尾へ同時に入ったときは先頭を優先する。
    func test全体が収まる一覧の両端へ同時に足すと先頭に留まる() async {
        let append = ShortListAppend(
            name: "両端", initial: Array(repeating: 100, count: 7), added: [100, 100], prepended: [100]
        )
        let (controller, window) = await showShortList(append)
        defer { window.isHidden = true }
        controller.update(configuration: makeConfiguration(append, updated: true))
        await KsPagingTestSupport.waitForItems(append.updated.count, in: controller)
        await KsPagingTestSupport.settleLayout(controller)
        XCTAssertEqual(
            controller.collectionView.contentOffset.y,
            -controller.collectionView.adjustedContentInset.top,
            accuracy: 0.5
        )
    }

    // 先頭のままになる追加でも、一緒に出した末尾への命令で末尾を見せられる。
    func test1画面を超えて足した後の末尾への命令は新しい末尾に着く() async {
        let append = ShortListAppend(name: "命令", initial: [180], added: Array(repeating: 78, count: 50))
        let (controller, window) = await showShortList(append)
        defer { window.isHidden = true }
        let scrollController = KsScrollController()
        var configuration = makeConfiguration(append, updated: true)
        configuration.scrollController = scrollController
        controller.update(configuration: configuration)
        scrollController.scrollToEnd(animated: false)
        // 命令は、差し替えの動きが終わってから実行される。
        await KsPagingTestSupport.waitUntil("末尾", value: {
            (controller.collectionView.contentOffset.y, KsPagingTestSupport.bottomOffset(in: controller))
        }) { $0.0 > 1_000 && abs($0.0 - $0.1) < 1 }
    }

    // ルートのフッターだけを付けた 0 件の一覧に項目が届いても、先頭から見せる。
    func testフッターだけの0件の一覧に項目が届くと先頭から見せる() async {
        let append = ShortListAppend(name: "0 件", initial: [], added: Array(repeating: 78, count: 50), footer: true)
        let (controller, window) = await showShortList(append)
        defer { window.isHidden = true }
        controller.update(configuration: makeConfiguration(append, updated: true))
        await KsPagingTestSupport.waitForItems(append.updated.count, in: controller)
        await KsPagingTestSupport.settleLayout(controller)
        XCTAssertEqual(
            controller.collectionView.contentOffset.y,
            -controller.collectionView.adjustedContentInset.top,
            accuracy: 0.5
        )
    }

    // MARK: - 部品

    // 短い一覧への追加。数は行の高さ。
    private struct ShortListAppend {
        let name: String
        var initial: [CGFloat]
        var added: [CGFloat]
        var prepended: [CGFloat] = []
        // 差し替えで無くなる、始めの項目の後ろの件数。
        var removedCount = 0
        // 差し替えで、始めの項目の並びも逆にするか。
        var reversesInitial = false
        var layout = KsCollectionLayout.list
        // 足した項目を新しいグループにするか。false ならグループを宣言しない。
        var addsGroup = false
        // 足したグループの 1 つの件数。
        var addedGroupSize = 1_000
        // 足したグループの見出しの高さ。
        var headerHeight: CGFloat = 30
        var pagingState: KsPagingState?
        var footer = false

        // 始めの項目は 0 から、足した項目は 1,000 から、先頭に足した項目は 2,000 からの番号にする。
        var initialRows: [Int] { initial.indices.map { $0 } }
        var updated: [Int] {
            let kept = Array(initialRows.dropLast(removedCount))
            return prepended.indices.map { 2_000 + $0 } + (reversesInitial ? kept.reversed() : kept)
                + added.indices.map { 1_000 + $0 }
        }

        func group(of id: Int) -> Int {
            id < 1_000 ? 0 : 1 + (id - 1_000) / addedGroupSize
        }

        func height(of id: Int) -> CGFloat {
            switch id {
            case 2_000...: prepended[id - 2_000]
            case 1_000...: added[id - 1_000]
            default: initial[id]
            }
        }

        static let overflowing = [
            ShortListAppend(name: "list", initial: [180], added: Array(repeating: 78, count: 50)),
            ShortListAppend(
                name: "グリッド", initial: [180, 180], added: Array(repeating: 78, count: 50), layout: .grid(columns: .fixed(2))
            ),
            ShortListAppend(name: "新しいグループ", initial: [180], added: Array(repeating: 78, count: 50), addsGroup: true),
            ShortListAppend(name: "フッター", initial: [180], added: Array(repeating: 78, count: 50), footer: true),
            ShortListAppend(name: "終端の後", initial: [180], added: Array(repeating: 78, count: 50), pagingState: .endReached),
            ShortListAppend(name: "1 件を残す", initial: [180, 180], added: Array(repeating: 78, count: 50), removedCount: 1),
            ShortListAppend(
                name: "並び順も変わる", initial: [180, 180], added: Array(repeating: 78, count: 50), reversesInitial: true
            ),
            ShortListAppend(name: "ちょうど 1 画面の一覧", initial: [844], added: Array(repeating: 78, count: 50)),
            // 足した項目の一部が最終行の空きに入る。行の数で数えないと収まると誤る (実際は 990pt)。
            ShortListAppend(
                name: "最終行に空きのあるグリッド", initial: [600], added: Array(repeating: 330, count: 11), layout: .grid(columns: .fixed(3))
            ),
            ShortListAppend(
                name: "同じ行に高さの違う項目", initial: [600, 600, 600],
                added: (0..<12).map { $0.isMultiple(of: 3) ? 330 : 30 }, layout: .grid(columns: .fixed(3))
            ),
            ShortListAppend(name: "最後の項目だけ低い行", initial: [100, 100], added: [1_300, 50], layout: .grid(columns: .fixed(2))),
            // 実際は 1,140pt。画面の外の見出しを推定の高さで数えると、収まると誤る。
            ShortListAppend(
                name: "高い見出しの 1 件ずつのグループ", initial: Array(repeating: 100, count: 12), added: Array(repeating: 30, count: 6),
                layout: .grid(columns: .fixed(4)), addsGroup: true, addedGroupSize: 1, headerHeight: 160
            ),
            ShortListAppend(name: "前からある行より高い行", initial: [44], added: Array(repeating: 200, count: 8)),
            ShortListAppend(name: "1 画面より高い 1 件", initial: [100, 100], added: [1_300]),
        ]

        static let fitting = [
            ShortListAppend(name: "list", initial: Array(repeating: 100, count: 7), added: Array(repeating: 100, count: 4)),
            ShortListAppend(
                name: "グリッド", initial: Array(repeating: 100, count: 14), added: Array(repeating: 100, count: 8),
                layout: .grid(columns: .fixed(2))
            ),
            ShortListAppend(
                name: "新しいグループ", initial: Array(repeating: 100, count: 7), added: Array(repeating: 100, count: 4), addsGroup: true
            ),
            ShortListAppend(
                name: "フッター", initial: Array(repeating: 100, count: 7), added: Array(repeating: 100, count: 4), footer: true
            ),
            ShortListAppend(
                name: "終端の後", initial: Array(repeating: 100, count: 7), added: Array(repeating: 100, count: 4), pagingState: .endReached
            ),
            // 見出しは 1 度しか現れない。項目の数だけ数えると収まらないと誤る。
            ShortListAppend(
                name: "高い見出し", initial: [420], added: Array(repeating: 50, count: 6), addsGroup: true, headerHeight: 350
            ),
            ShortListAppend(name: "前からある行より低い行", initial: [600], added: Array(repeating: 50, count: 8)),
        ]
    }

    private func showShortList(_ append: ShortListAppend) async -> (KsCollectionViewController<KsPagingRow>, UIWindow) {
        let controller = KsCollectionViewController(configuration: makeConfiguration(append, updated: false))
        let window = show(controller)
        await KsPagingTestSupport.waitForItems(append.initial.count, in: controller)
        await KsPagingTestSupport.settleLayout(controller)
        XCTAssertLessThan(KsPagingTestSupport.bottomOffset(in: controller), 1, "前提: 全体が収まる (\(append.name))")
        return (controller, window)
    }

    private func makeConfiguration(_ append: ShortListAppend, updated: Bool) -> KsCollectionConfiguration<KsPagingRow> {
        let rows = (updated ? append.updated : append.initialRows).map { KsPagingRow(id: $0, group: append.group(of: $0)) }
        var view = KsCollectionView(rows, layout: append.layout) { row in
            KsPagingFixedView(text: "\(row.id)", height: append.height(of: row.id))
        }
        if append.addsGroup {
            view = view.groups(by: \.group) { group, _ in FixedHeightView(text: "\(group)", height: group > 0 ? append.headerHeight : 30) }
        }
        if let state = append.pagingState {
            view = view.paging(state) {}
        }
        if append.footer {
            view = view.footer { FixedHeightView(text: "フッター", height: 50) }
        }
        return view.configuration
    }

    // 末尾への挿入と同じ更新で起きる変化。高さが推定に戻るか、初めて測られるものを並べる。
    private struct EndChange {
        let name: String
        var paging = true
        var unevenRows = false
        var addedCount = 1
        var bottomPadding: (CGFloat, CGFloat) = (50, 50)
        var rowSpacing: (CGFloat, CGFloat) = (0, 0)
        var footerHeight: (CGFloat, CGFloat)?
        // 見出しを固定した 1 つのグループにするか。
        var pinnedHeader = false

        static let all = [
            EndChange(name: "ページング・下の余白", bottomPadding: (50, 120)),
            EndChange(name: "ページング・行間", rowSpacing: (0, 6)),
            EndChange(name: "利用者のフッターの高さ", paging: false, footerHeight: (40, 160)),
            EndChange(name: "不揃いな行を多く足す", unevenRows: true, addedCount: 30),
            EndChange(name: "不揃いな行・下の余白・行間", unevenRows: true, addedCount: 3, bottomPadding: (50, 120), rowSpacing: (0, 6)),
            EndChange(name: "行間を狭める", paging: false, rowSpacing: (6, 0)),
            EndChange(name: "固定した見出し・不揃いな行", paging: false, unevenRows: true, addedCount: 3, pinnedHeader: true),
            EndChange(
                name: "固定した見出し・不揃いな行・下の余白を狭める",
                paging: false,
                unevenRows: true,
                addedCount: 3,
                bottomPadding: (120, 50),
                pinnedHeader: true
            ),
        ]
    }

    private func makeConfiguration(
        rows: [KsPagingRow],
        change: EndChange,
        updated: Bool
    ) -> KsCollectionConfiguration<KsPagingRow> {
        func value(_ pair: (CGFloat, CGFloat)) -> CGFloat { updated ? pair.1 : pair.0 }
        var view = KsCollectionView(
            rows,
            layout: .list(rowSpacing: value(change.rowSpacing)),
            contentPadding: EdgeInsets(top: 0, leading: 0, bottom: value(change.bottomPadding), trailing: 0)
        ) { row in
            KsPagingFixedView(
                text: "\(row.id)",
                height: change.unevenRows ? [44, 87, 60, 130, 52, 44, 100][row.id % 7] : Self.rowHeight
            )
        }
        if change.pinnedHeader {
            view = view.groups(by: \.group) { _, _ in FixedHeightView(text: "見出し", height: 30) }
        }
        if change.paging {
            view = view.paging(.endReached) {}
        }
        if let footerHeight = change.footerHeight {
            view = view.footer { KsPagingFixedView(text: "フッター", height: value(footerHeight)) }
        }
        return view.configuration
    }

    private struct RowView: View {
        let row: Row

        var body: some View {
            Text("\(row.id)")
                .frame(maxWidth: .infinity, minHeight: KsEdgeInsertionTests.rowHeight, maxHeight: KsEdgeInsertionTests.rowHeight)
        }
    }

    private struct FixedHeightView: View {
        let text: String
        let height: CGFloat

        var body: some View {
            Text(text).frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        }
    }

    // 画面より十分長い 60 件を、20 件ずつ 3 つのグループに分ける。
    private func makeRows() -> [Row] {
        (0..<60).map { Row(id: $0, group: ["A", "B", "C"][$0 / 20]) }
    }

    private func makeConfiguration(rows: [Row], shape: Shape) -> KsCollectionConfiguration<Row> {
        var view = KsCollectionView(rows, layout: shape.layout) { row in RowView(row: row) }
        if shape.grouped {
            view = view.groups(by: \.group) { group, _ in FixedHeightView(text: group, height: 30) }
        }
        if shape.footer {
            view = view.footer { FixedHeightView(text: "フッター", height: 50) }
        }
        var configuration = view.configuration
        configuration.showsSeparators = false
        return configuration
    }

    private func show(_ controller: UIViewController) -> UIWindow {
        let window = UIWindow(frame: CGRect(origin: .zero, size: Self.size))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.loadViewIfNeeded()
        controller.view.layoutIfNeeded()
        return window
    }

    // ビューに付いている動きの出発点を、今の値からの差で返す。重ねた動きは足し合わせて描かれる。
    private func animationStarts(of view: UIView, keyPath: String) -> [NSValue] {
        (view.layer.animationKeys() ?? [])
            .compactMap { view.layer.animation(forKey: $0) as? CABasicAnimation }
            .filter { $0.keyPath == keyPath && $0.isAdditive }
            .compactMap { $0.fromValue as? NSValue }
    }

    // 表示位置の動きが終わるまで、固定中の見出しが描かれている位置が、止まる位置から外れない。
    private func assertPinnedHeaderStaysWhileMoving(in controller: KsCollectionViewController<KsPagingRow>) async {
        let collectionView = controller.collectionView!
        let clock = ContinuousClock()
        let deadline = clock.now + .seconds(5)
        var movingFrameCount = 0
        while collectionView.layer.animation(forKey: "bounds.origin") != nil {
            guard clock.now < deadline else { return XCTFail("表示位置の動きが期限内に終わりませんでした") }
            let header = collectionView.visibleSupplementaryViews(ofKind: KsSupplementaryKind.groupHeader).first
            if let list = collectionView.layer.presentation(), let drawn = header?.layer.presentation() {
                let position = drawn.frame.minY - list.bounds.minY
                XCTAssertEqual(position, collectionView.safeAreaInsets.top, accuracy: 1, "固定中の見出しが止まる位置から外れています")
                if abs(list.bounds.minY - collectionView.bounds.minY) > 1 {
                    movingFrameCount += 1
                }
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertGreaterThan(movingFrameCount, 0, "前提: 表示位置が動いている間に測っている")
    }

    // 描かれている行の上端と下端 (画面の上端から) を、配列の順に返す。現れる途中の透明な行も含める。
    private func drawnSpans(in collectionView: UICollectionView) -> [(offset: Int, minY: CGFloat, maxY: CGFloat)] {
        let top = (collectionView.layer.presentation() ?? collectionView.layer).bounds.minY
        return collectionView.visibleCells.compactMap { cell in
            let layer = cell.layer.presentation() ?? cell.layer
            guard
                layer.frame.maxY > top, layer.frame.minY < top + collectionView.bounds.height,
                let indexPath = collectionView.indexPath(for: cell),
                let offset = ksItemOffset(for: indexPath, in: collectionView)
            else {
                return nil
            }
            return (offset, layer.frame.minY - top, layer.frame.maxY - top)
        }
        .sorted { $0.offset < $1.offset }
    }

    private func bottomOffset(in controller: KsCollectionViewController<Row>) -> CGFloat {
        let collectionView = controller.collectionView!
        let insets = collectionView.adjustedContentInset
        // 表示先がウインドウに載っていない間は contentSize の反映が遅れるため、レイアウトの値から求める。
        let contentHeight = collectionView.collectionViewLayout.collectionViewContentSize.height
        return max(-insets.top, contentHeight + insets.bottom - collectionView.bounds.height)
    }

    // 末尾まで送り、自己サイズの解き直しで末尾が動かなくなるまで送り直す。
    private func scrollToBottom(in controller: KsCollectionViewController<Row>) async {
        for _ in 0..<5 {
            await settleLayout(in: controller)
            let bottom = bottomOffset(in: controller)
            if abs(controller.collectionView.contentOffset.y - bottom) < 0.5 {
                return
            }
            controller.collectionView.setContentOffset(CGPoint(x: 0, y: bottom), animated: false)
            controller.collectionView.layoutIfNeeded()
        }
        XCTFail("末尾まで送れませんでした")
    }

    private func itemFrame(offset: Int, in controller: KsCollectionViewController<Row>) -> CGRect? {
        guard let indexPath = ksIndexPathIfPresent(forItemOffset: offset, in: controller.collectionView) else {
            return nil
        }
        return controller.collectionView.collectionViewLayout.layoutAttributesForItem(at: indexPath)?.frame
    }

    private func assertVisible(
        offset: Int,
        in controller: KsCollectionViewController<Row>,
        label: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let bounds = controller.collectionView.bounds
        guard let frame = itemFrame(offset: offset, in: controller) else {
            XCTFail("\(label) の位置を取得できませんでした", file: file, line: line)
            return
        }
        XCTAssertTrue(
            bounds.insetBy(dx: 0, dy: -0.5).contains(frame),
            "\(label) が表示範囲に入っていません (\(frame) / \(bounds))",
            file: file,
            line: line
        )
    }

    private func waitForItems(_ count: Int, in controller: KsCollectionViewController<Row>) async {
        let clock = ContinuousClock()
        let deadline = clock.now + .seconds(3)
        while clock.now < deadline {
            if controller.appliedItemIdentifiers.count == count {
                controller.collectionView.layoutIfNeeded()
                return
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("\(count) 件の snapshot が期限内に適用されませんでした。実測値: \(controller.appliedItemIdentifiers.count)")
    }

    // 差分のアニメーションと自己サイズの解き直しが止まり、内容の高さと表示位置が動かなくなるまで待つ。
    private func settleLayout(in controller: KsCollectionViewController<Row>) async {
        let clock = ContinuousClock()
        let deadline = clock.now + .seconds(5)
        var last = (controller.collectionView.contentSize.height, controller.collectionView.contentOffset.y)
        var quietSince = clock.now
        while clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
            controller.collectionView.layoutIfNeeded()
            let current = (controller.collectionView.contentSize.height, controller.collectionView.contentOffset.y)
            if current != last {
                last = current
                quietSince = clock.now
            } else if clock.now - quietSince >= .milliseconds(400) {
                return
            }
        }
        XCTFail("内容の高さと表示位置が期限内に静止しませんでした。実測値: \(last)")
    }
}
#endif
