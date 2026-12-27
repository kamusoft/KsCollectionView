#if canImport(UIKit)
import SwiftUI
import UIKit
import XCTest
@_spi(KsMeasurement) @testable import KsCollectionView

/// グループの見出しの中身の高さが表示中に変わったとき、枠が中身を外さずに新しい高さへ合い、
/// すぐ下の行がすぐ下に残ることを実レイアウトの上で確かめる。
@MainActor
final class KsGroupHeaderHeightTests: XCTestCase {
    private typealias Support = KsPagingTestSupport
    private typealias Controller = KsCollectionViewController<KsPagingRow>
    private static let size = CGSize(width: 390, height: 800)
    private static let rowHeight: CGFloat = 44
    // グループごとの件数。先頭の 2 つは小さく、見出しが 2 つ以上見える位置と押し上げの途中を作れる。
    private static let small = [8, 8, 30, 30]
    // 500 件ごとの塊に割れるグループと、割れないグループ。
    private static let large = [1300, 20]

    // MARK: - 見出しの高さだけの変化

    func test見えている見出しの枠が新しい高さになりすぐ下の行はすぐ下に残る() async {
        // 固定する見出しは、先頭・固定中・次の見出しに押し上げられている途中。固定しない見出しは、先頭・途中まで隠れた位置。
        for (pinned, offsets) in [(true, [CGFloat(0), 100, 320]), (false, [0, 20])] {
            let controller = makeController(Self.small, header: 40, pinned: pinned)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(76, in: controller)
            for offset in offsets {
                Support.scroll(controller, to: offset)
                for height in [CGFloat(100), 40] {
                    let label = "固定 \(pinned) / 表示位置 \(offset) / → \(height)"
                    let before = headerGaps(in: controller)
                    controller.update(configuration: makeConfiguration(Self.small, header: height, pinned: pinned))
                    assertHeaders(height, in: controller, label)
                    assertGaps(headerGaps(in: controller), equal: before, label)
                    XCTAssertEqual(controller.collectionView.contentOffset.y, offset, accuracy: 0.5, "表示位置が動いています (\(label))")
                }
            }
            await Support.settleLayout(controller)
            assertHeaders(40, in: controller, "落ち着いた後 / 固定 \(pinned)")
        }
    }

    func test縮んで新しく見えた見出しも同じ更新で新しい内容と高さになる() async {
        // 固定しない見出しが表示範囲の上へ出てビューが使い回される条件と、縮んだ分だけ次々に見出しが現れる条件。
        let cases: [(pinned: Bool, rows: Int, from: CGFloat, to: CGFloat, offset: CGFloat)] = [
            (false, 3, 100, 40, 60), (true, 1, 200, 44, 0), (false, 1, 200, 44, 0),
        ]
        for (pinned, count, from, to, offset) in cases {
            func configuration(_ height: CGFloat) -> KsCollectionConfiguration<KsPagingRow> {
                makeConfiguration(Array(repeating: count, count: 40), pinned: pinned) { group, _ in
                    KsPagingLabeledView(label: "\(group) \(height)", height: height)
                }
            }
            let label = "固定 \(pinned) / \(count) 行 / \(from) → \(to)"
            let controller = Controller(configuration: configuration(from))
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(count * 40, in: controller)
            Support.scroll(controller, to: offset)

            controller.update(configuration: configuration(to))
            assertHeaders(to, in: controller, label)
            XCTAssertEqual(
                headerViews(in: controller).map { Support.probeLabels(in: $0) },
                visibleHeaderSections(in: controller).map { ["\($0) \(to)"] },
                "前の内容の見出しが残っています (\(label))"
            )
        }
    }

    func test表示範囲の上に出た固定しない見出しの高さが変わっても見えている行を保つ() async {
        for keepsView in [false, true] {
            let controller = makeController(Self.small, header: 40, pinned: false)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(76, in: controller)
            if keepsView {
                // レイアウトを確定させずに送ると、見出しは表示範囲の外でもビューが残っている。
                controller.collectionView.contentOffset.y = 100
                XCTAssertNotNil(headerView(section: 0, in: controller))
            } else {
                Support.scroll(controller, to: 100)
                XCTAssertNil(headerView(section: 0, in: controller))
            }
            let before = rowPosition(3, in: controller)

            controller.update(configuration: makeConfiguration(Self.small, header: 100, pinned: false))
            await Support.settleLayout(controller)
            XCTAssertEqual(rowPosition(3, in: controller), before, accuracy: 0.5, "見えている行が動いています (ビューが残る \(keepsView))")

            Support.scroll(controller, to: 0)
            assertHeaders(100, in: controller, "先頭へ戻った後 (ビューが残る \(keepsView))")
        }
    }

    func test塊に割れたグループの途中でもすぐ下の行はすぐ下に残る() async {
        let controller = makeController(Self.large, header: 40)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(1320, in: controller)
        // 先頭の塊・塊の境目 (2 つの塊の見出しが重なる)・先頭の塊の見出しが見えない 2 つ目の塊。
        for (offset, sections) in [(CGFloat(2000), [0]), (21950, [0, 1]), (24000, [1])] {
            var position = controller.collectionView.contentOffset.y
            while position < offset {
                position = min(offset, position + 700)
                Support.scroll(controller, to: position)
            }
            XCTAssertEqual(visibleHeaderSections(in: controller), sections)
            for height in [CGFloat(100), 40] {
                let label = "表示位置 \(offset) / → \(height)"
                let before = headerGaps(in: controller)
                controller.update(configuration: makeConfiguration(Self.large, header: height))
                assertHeaders(height, in: controller, label)
                assertGaps(headerGaps(in: controller), equal: before, label)
            }
        }
    }

    func test高さが変わった後に塊の境目をまたいでも行は送った量だけ動く() async {
        let controller = makeController(Self.large, header: 40)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(1320, in: controller)
        for position in stride(from: CGFloat(700), through: 24000, by: 700) {
            Support.scroll(controller, to: position)
        }
        XCTAssertEqual(visibleHeaderSections(in: controller), [1])
        controller.update(configuration: makeConfiguration(Self.large, header: 100))

        // 2 つ目の塊から、境目を越えて先頭の塊へ戻る。
        var sections: Set<Int> = []
        for _ in 0..<12 {
            let row = controller.collectionView.indexPathsForVisibleItems.sorted().dropFirst(3).first
            let offset = controller.collectionView.contentOffset.y
            let position = row.flatMap { controller.collectionView.layoutAttributesForItem(at: $0)?.frame.minY }
            Support.scroll(controller, to: offset - 250)
            let moved = row.flatMap { controller.collectionView.layoutAttributesForItem(at: $0)?.frame.minY }
            XCTAssertEqual((moved ?? .nan) - controller.collectionView.contentOffset.y, (position ?? .nan) - offset + 250, accuracy: 0.5)
            assertHeaders(100, in: controller, "表示位置 \(offset - 250)")
            sections.formUnion(visibleHeaderSections(in: controller))
        }
        XCTAssertEqual(sections, [0, 1], "塊の境目をまたいでいません")
    }

    func test先頭を一度も見ていないグループの途中でもすぐ下の行はすぐ下に残る() async {
        for (from, to) in [(CGFloat(40), CGFloat(100)), (200, 100)] {
            let controller = makeController(Self.large, header: from)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(1320, in: controller)
            controller.collectionView.scrollToItem(at: IndexPath(item: 40, section: 1), at: .top, animated: false)
            controller.collectionView.collectionViewLayout.invalidateLayout()
            await Support.settleLayout(controller)
            // 場所を取る先頭の塊の見出しは、まだ推定の高さ。
            XCTAssertEqual(headerHeight(section: 0, in: controller), KsEstimatedHeight.defaultValue)
            assertHeaders(from, in: controller, "元の高さ")
            let before = headerGaps(in: controller)

            controller.update(configuration: makeConfiguration(Self.large, header: to))
            assertHeaders(to, in: controller, "\(from) → \(to)")
            assertGaps(headerGaps(in: controller), equal: before, "\(from) → \(to)")
        }
    }

    func test見出しが縮んで内容が短くなると新しい末尾に合わせる() async {
        let controller = makeController(Self.small, header: 100)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(76, in: controller)
        await Support.scrollToBottom(controller)

        controller.update(configuration: makeConfiguration(Self.small, header: 40))
        assertHeaders(40, in: controller, "末尾")
        XCTAssertEqual(controller.collectionView.contentOffset.y, Support.bottomOffset(in: controller), accuracy: 0.5)
    }

    // MARK: - 中身の保持とくり返し

    func test見出しの中の状態だけの変化がくり返しても追従する() async {
        for pinned in [true, false] {
            let model = KsGroupHeaderModel()
            let controller = Controller(configuration: makeConfiguration(Self.small, pinned: pinned) { _, _ in
                KsObservedGroupHeader(model: model)
            })
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(76, in: controller)
            for round in 1...20 {
                let before = headerGaps(in: controller)
                let height: CGFloat = round.isMultiple(of: 2) ? 40 : 100
                model.height = height
                await Support.waitUntil(
                    "内側の変化への追従 (固定 \(pinned)、\(round) 回目)",
                    value: { self.headerHeights(in: controller) }
                ) {
                    $0.allSatisfy { abs($0 - height) < 0.5 }
                }
                controller.collectionView.layoutIfNeeded()
                assertGaps(headerGaps(in: controller), equal: before, "固定 \(pinned)、\(round) 回目")
                // 1 度追従しなくなったら、残りの回も期限まで待つことになるため、そこでやめる。
                guard headerHeights(in: controller).allSatisfy({ abs($0 - height) < 0.5 }) else { return }
            }
        }
    }

    func test更新がくり返し届いても中身を外さずに追従し変わらない更新では測り直さない() async {
        let model = KsGroupHeaderModel()
        func configuration(_ height: CGFloat) -> KsCollectionConfiguration<KsPagingRow> {
            makeConfiguration(Self.small) { group, _ in KsCountingGroupHeader(model: model, group: group, height: height) }
        }
        let controller = Controller(configuration: configuration(40))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(76, in: controller)
        Support.scroll(controller, to: 100)
        let hosted = headerView(section: 0, in: controller)?.hostedContentView
        XCTAssertNotNil(hosted)

        for round in 1...20 {
            let height: CGFloat = round.isMultiple(of: 2) ? 40 : 100
            controller.update(configuration: configuration(height))
            await nextRunLoop()
            assertHeaders(height, in: controller, "\(round) 回目")
        }
        let count = controller.groupHeaderRemeasureCount
        for _ in 0..<30 {
            controller.update(configuration: configuration(40))
            await nextRunLoop()
        }
        XCTAssertEqual(controller.groupHeaderRemeasureCount, count, "高さが変わらないのに測り直しています")
        controller.update(configuration: configuration(100))
        assertHeaders(100, in: controller, "変わらない更新の後")
        XCTAssertTrue(headerView(section: 0, in: controller)?.hostedContentView === hosted, "中身のビューが作り直されています")
        XCTAssertEqual(model.appearCounts[0], 1, "中身が外れて表示し直されています")
    }

    // MARK: - ほかの変化と同時

    func test固定中の見出しの高さとほかの変化が同時に届いても1つずつ届いたときと同じ位置になる() async {
        let more = (0..<3).map { KsPagingRow(id: 90_000 + $0, group: 0) }
        let tail = (0..<5).map { KsPagingRow(id: 91_000 + $0, group: 3) }
        let rows = Self.rows(Self.small)
        let changes: [(name: String, rows: [KsPagingRow], layout: KsCollectionLayout, from: CGFloat, to: CGFloat)] = [
            ("見えている行の上に追加", more + rows, .list, 40, 100),
            ("両端に追加", more + rows + tail, .list, 100, 40),
            ("行間", rows, .list(rowSpacing: 6), 40, 100),
        ]
        for change in changes {
            var positions: [CGFloat] = []
            for separately in [true, false] {
                let controller = makeController(Self.small, header: change.from)
                let window = Support.show(controller, size: Self.size)
                defer { window.isHidden = true }
                await Support.waitForItems(76, in: controller)
                Support.scroll(controller, to: 100)
                if separately {
                    controller.update(configuration: makeConfiguration(Self.small, header: change.to))
                    controller.collectionView.layoutIfNeeded()
                }
                controller.update(configuration: makeConfiguration(rows: change.rows, layout: change.layout, header: change.to))
                await Support.waitUntil("差分の適用の終わり (\(change.name))", value: { controller.isApplyingSnapshot }) { !$0 }
                await Support.waitForItems(change.rows.count, in: controller)
                assertHeaders(change.to, in: controller, change.name)
                positions.append(rowPosition(id: 4, in: controller))
            }
            XCTAssertEqual(positions[1], positions[0], accuracy: 0.5, change.name)
        }
    }

    func test末尾を表示中に見出しの高さと項目の追加が同時に届いても1つの動きで正しい位置に着く() async {
        let rows = Self.rows(Self.small)
        let tail = (0..<5).map { KsPagingRow(id: 91_000 + $0, group: 3) }
        let above = (0..<3).map { KsPagingRow(id: 90_000 + $0, group: 0) }
        // 見出しの高さは、固定の値か、グループの項目の数で決まる値。
        let cases: [(name: String, rows: [KsPagingRow], from: CGFloat?, to: CGFloat?)] = [
            ("末尾に追加 40 → 100", rows + tail, 40, 100),
            ("末尾に追加 100 → 40", rows + tail, 100, 40),
            ("末尾に追加・項目の数で変わる", rows + tail, nil, nil),
            ("見えている行の上に追加 100 → 40", above + rows, 100, 40),
        ]
        for (name, next, from, to) in cases {
            let controller = Controller(configuration: makeConfiguration(rows: rows, header: from))
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(76, in: controller)
            await Support.scrollToBottom(controller)
            let collectionView = controller.collectionView!
            let previousCells = Set(collectionView.visibleCells)

            controller.update(configuration: makeConfiguration(rows: next, header: to))
            XCTAssertEqual(collectionView.contentOffset.y, Support.bottomOffset(in: controller), accuracy: 0.5, "更新の中で末尾に合っていません (\(name))")
            // 新しいセルと見出しの中身は、大きさ 0 から広がらず、初めから置き場にある。
            let growing = (collectionView.visibleCells.filter { !previousCells.contains($0) } + headerViews(in: controller))
                .flatMap(\.subviews)
                .filter { view in
                    let sizes = animationStarts(of: view, keyPath: "bounds.size").map(\.cgSizeValue)
                    return abs(sizes.map(\.width).reduce(0, +)) > 0.5 || abs(sizes.map(\.height).reduce(0, +)) > 0.5
                }
            XCTAssertTrue(growing.isEmpty, "中身が広がりながら現れます (\(name))")
            // 動きの始めにも行が重ならず、行への操作が一覧に止められない。
            CATransaction.flush()
            let frames = collectionView.visibleCells.compactMap { $0.layer.presentation()?.frame }.sorted { $0.minY < $1.minY }
            XCTAssertGreaterThan(frames.count, 5, "見比べる行がありません (\(name))")
            for (upper, lower) in zip(frames, frames.dropFirst()) {
                XCTAssertLessThan(upper.maxY - lower.minY, 2, "行が重なっています (\(name))")
            }
            // 動きの間は、行の置き場に別の行や見出しが重なって見えていることがある。
            let touched = collectionView.visibleCells.filter { collectionView.bounds.contains($0.frame) }.map { cell in
                window.hitTest(cell.convert(CGPoint(x: cell.bounds.midX, y: cell.bounds.midY), to: window), with: nil)
            }
            func isInside(_ view: UIView?, _ containers: [UIView]) -> Bool {
                view.map { view in containers.contains { view.isDescendant(of: $0) } } ?? false
            }
            let rowsTouched = touched.filter { isInside($0, collectionView.visibleCells) }
            XCTAssertGreaterThan(rowsTouched.count, touched.count / 2, "行に触れません (\(name))")
            XCTAssertTrue(
                touched.allSatisfy { isInside($0, collectionView.visibleCells + headerViews(in: controller)) },
                "行への操作が一覧に止められています (\(name))"
            )

            await Support.waitForItems(next.count, in: controller)
            await Support.settleLayout(controller)
            assertHeaders(to ?? Self.heightByCount(35), in: controller, name)
            XCTAssertEqual(collectionView.contentOffset.y, Support.bottomOffset(in: controller), accuracy: 0.5, "末尾に留まっていません (\(name))")
        }
    }

    func test最後のページの到着と同時に見出しの高さが変わっても末尾へ送らない() async {
        let rows = Self.rows(Self.small)
        let tail = (0..<20).map { KsPagingRow(id: 91_000 + $0, group: 3) }
        func configuration(_ rows: [KsPagingRow], _ height: CGFloat, _ state: KsPagingState) -> KsCollectionConfiguration<KsPagingRow> {
            var configuration = makeConfiguration(rows: rows, header: height)
            configuration.paging = KsPaging(state: state, threshold: 0, onLoadMore: {})
            return configuration
        }
        var positions: [CGFloat] = []
        for separately in [true, false] {
            let controller = Controller(configuration: configuration(rows, 100, .appending))
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(76, in: controller)
            await Support.scrollToBottom(controller)
            if separately {
                controller.update(configuration: configuration(rows, 40, .appending))
                controller.collectionView.layoutIfNeeded()
            }
            controller.update(configuration: configuration(rows + tail, 40, .endReached))
            await Support.waitForItems(96, in: controller)
            await Support.settleLayout(controller)
            XCTAssertLessThan(controller.collectionView.contentOffset.y, Support.bottomOffset(in: controller) - 100, "末尾へ送っています")
            assertHeaders(40, in: controller, "最後のページの到着の後")
            positions.append(rowPosition(id: 30_025, in: controller))
        }
        XCTAssertEqual(positions[1], positions[0], accuracy: 0.5)
    }

    func test見出しが縮む途中の配置で次ページを要求しない() async {
        // 見出しが低くなると最後の行が見えるが、同じ更新で足した項目で、また見えなくなる。
        let probe = KsPagingProbe()
        func configuration(_ count: Int, _ height: CGFloat) -> KsCollectionConfiguration<KsPagingRow> {
            var configuration = makeConfiguration([count], header: height)
            configuration.paging = KsPaging(state: .idle, threshold: 0, onLoadMore: probe.loadMoreAction)
            return configuration
        }
        let controller = Controller(configuration: configuration(17, 100))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(17, in: controller)
        await Support.settleLayout(controller)
        XCTAssertEqual(probe.loadMoreCount, 0)

        controller.update(configuration: configuration(60, 40))
        await Support.waitForItems(60, in: controller)
        await Support.settleLayout(controller)
        assertHeaders(40, in: controller, "更新の後")
        XCTAssertEqual(probe.loadMoreCount, 0, "途中の配置で次ページを要求しています")
    }

    func test残るグループの見出しは動きの始めに新しくなり消える見出しには別のグループの内容が入らない() async {
        func configuration(
            _ rows: [KsPagingRow],
            by group: KeyPath<KsPagingRow, Int> = \.group,
            _ height: CGFloat
        ) -> KsCollectionConfiguration<KsPagingRow> {
            makeConfiguration(rows: rows, layout: .list, by: group, pinned: true, top: 0) { group, items in
                KsPagingLabeledView(label: "\(group) \(items.count) \(height)", height: height)
            }
        }
        let rows = Self.rows([3, 8, 30])
        // 1 つ目は先頭のグループの項目の削除。2 つ目は配列を変えずに、2 番目のグループが先頭と 1 つになる取り出し方への差し替え。
        let cases: [(name: String, next: KsCollectionConfiguration<KsPagingRow>, start: [[String]], end: [[String]])] = [
            (
                "グループの削除", configuration(rows.filter { $0.group != 0 }, 100),
                [["0 3 40.0"], ["1 8 100.0"], ["2 30 100.0"]], [["1 8 100.0"], ["2 30 100.0"]]
            ),
            (
                "取り出し方の差し替え", configuration(rows, by: \.groupMergingFirstTwo, 100),
                [["0 11 100.0"], ["1 8 40.0"], ["2 30 100.0"]], [["0 11 100.0"], ["2 30 100.0"]]
            ),
        ]
        for (name, next, start, end) in cases {
            let controller = Controller(configuration: configuration(rows, 40))
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(41, in: controller)
            let views = headerViews(in: controller)
            XCTAssertEqual(views.count, 3)

            controller.update(configuration: next)
            controller.collectionView.layoutIfNeeded()
            XCTAssertEqual(views.map { Support.probeLabels(in: $0) }, start, "動きの始め (\(name))")
            for (view, labels) in zip(views, start) where labels[0].hasSuffix(" 100.0") {
                XCTAssertEqual(view.frame.height, 100, accuracy: 0.5, "動きの始めの枠 (\(name) / \(labels[0]))")
            }

            await Support.waitUntil("差分の適用の終わり (\(name))", value: { controller.isApplyingSnapshot }) { !$0 }
            await Support.settleLayout(controller)
            assertHeaders(100, in: controller, name)
            XCTAssertEqual(headerViews(in: controller).map { Support.probeLabels(in: $0) }, end, "落ち着いた後 (\(name))")
        }
    }

    #if !DEBUG
    func testReleaseでは重複IDを畳んだ後の項目で見出しを作る() async {
        // 同じ安定 ID の 2 件を後勝ちで畳むと前と同じ並びになり、差分が出ない更新。
        let rows = Self.rows([3])
        let controller = Controller(configuration: makeConfiguration(rows: rows, header: nil))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(3, in: controller)
        assertHeaders(Self.heightByCount(3), in: controller, "はじめ")

        controller.update(configuration: makeConfiguration(rows: [rows[1]] + rows, header: nil))
        XCTAssertEqual(controller.appliedItemIdentifiers.count, 3)
        assertHeaders(Self.heightByCount(3), in: controller, "重複のある更新の後")
    }
    #endif

    func test固定しない見出しは余白が変わる更新でも中身の高さになる() async {
        for to in [CGFloat(100), 60] {
            let controller = makeController(Self.small, header: 100, pinned: false)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(76, in: controller)

            controller.update(configuration: makeConfiguration(Self.small, header: to, pinned: false, top: 30))
            assertHeaders(to, in: controller, "100 → \(to)")
            await Support.settleLayout(controller)
            assertHeaders(to, in: controller, "落ち着いた後 100 → \(to)")
        }
    }

    // MARK: - ドラッグと命令

    func test並べ替えのドラッグ中は見出しの高さを変えず終わってから追従する() async {
        let model = KsGroupHeaderModel()
        var configuration = makeConfiguration(Self.small) { _, _ in KsObservedGroupHeader(model: model) }
        configuration.reorder = KsReorder(isEnabled: true, onMove: { _ in true })
        let controller = Controller(configuration: configuration)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(76, in: controller)
        Support.scroll(controller, to: 100)
        controller.beginReorderDrag(identifier: AnyHashable(5))

        model.height = 100
        await Support.waitUntil("中身の高さの変化", value: { self.headerView(section: 0, in: controller)?.measuredHeight() ?? 0 }) { $0 == 100 }
        await nextRunLoop()
        assertHeaders(40, in: controller, "ドラッグ中")

        controller.endReorderDrag()
        assertHeaders(100, in: controller, "ドラッグの後")
    }

    func test命令のスクロールの途中で見出しの高さが変わっても項目は見出しのすぐ下に着く() async {
        let scrollController = KsScrollController()
        func configuration(_ height: CGFloat) -> KsCollectionConfiguration<KsPagingRow> {
            var configuration = makeConfiguration(Self.small, header: height)
            configuration.scrollController = scrollController
            return configuration
        }
        let controller = Controller(configuration: configuration(40))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(76, in: controller)

        scrollController.scrollTo(id: 20_012, position: .start, animated: true)
        await Support.waitUntil("命令の動き始め", value: { controller.collectionView.contentOffset.y }) { $0 > 100 }
        XCTAssertTrue(controller.isCommandScrolling)
        controller.update(configuration: configuration(100))
        await Support.waitUntil("命令の終わり", value: { controller.isCommandScrolling }) { !$0 }
        controller.collectionView.layoutIfNeeded()
        let header = headerFrames(in: controller).first ?? .zero
        XCTAssertEqual(header.height, 100, accuracy: 0.5)
        XCTAssertEqual(rowPosition(id: 20_012, in: controller), header.maxY, accuracy: 0.5)
    }

    // MARK: - 部品

    private static func rows(_ sizes: [Int]) -> [KsPagingRow] {
        sizes.enumerated().flatMap { group, count in
            (0..<count).map { KsPagingRow(id: group * 10_000 + $0, group: group) }
        }
    }

    private static func heightByCount(_ count: Int) -> CGFloat {
        20 + CGFloat(count)
    }

    private func makeController(_ sizes: [Int], header: CGFloat, pinned: Bool = true) -> Controller {
        Controller(configuration: makeConfiguration(sizes, header: header, pinned: pinned))
    }

    private func makeConfiguration(
        _ sizes: [Int],
        header: CGFloat,
        pinned: Bool = true,
        top: CGFloat = 0
    ) -> KsCollectionConfiguration<KsPagingRow> {
        makeConfiguration(rows: Self.rows(sizes), header: header, pinned: pinned, top: top)
    }

    // `header` を渡さなければ、グループの項目の数で決まる高さの見出しにする。
    private func makeConfiguration(
        rows: [KsPagingRow],
        layout: KsCollectionLayout = .list,
        header: CGFloat?,
        pinned: Bool = true,
        top: CGFloat = 0
    ) -> KsCollectionConfiguration<KsPagingRow> {
        makeConfiguration(rows: rows, layout: layout, pinned: pinned, top: top) { group, items in
            KsPagingFixedView(text: "見出し \(group)", height: header ?? Self.heightByCount(items.count))
        }
    }

    private func makeConfiguration<Header: View>(
        _ sizes: [Int],
        pinned: Bool = true,
        @ViewBuilder header: @escaping (Int, [KsPagingRow]) -> Header
    ) -> KsCollectionConfiguration<KsPagingRow> {
        makeConfiguration(rows: Self.rows(sizes), layout: .list, pinned: pinned, top: 0, header: header)
    }

    private func makeConfiguration<Header: View>(
        rows: [KsPagingRow],
        layout: KsCollectionLayout,
        by group: KeyPath<KsPagingRow, Int> = \.group,
        pinned: Bool,
        top: CGFloat,
        @ViewBuilder header: @escaping (Int, [KsPagingRow]) -> Header
    ) -> KsCollectionConfiguration<KsPagingRow> {
        var configuration = KsCollectionView(
            rows,
            layout: layout,
            contentPadding: EdgeInsets(top: top, leading: 0, bottom: 0, trailing: 0)
        ) { row in
            KsPagingFixedView(text: "\(row.id)", height: Self.rowHeight)
        }
        .groups(by: group, pinnedHeaders: pinned, header: header)
        .configuration
        configuration.showsSeparators = false
        return configuration
    }

    // 1 回の実行機会の間だけ譲る。
    private func nextRunLoop() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
    }

    private func visibleHeaderSections(in controller: Controller) -> [Int] {
        controller.collectionView.layoutIfNeeded()
        return controller.collectionView
            .indexPathsForVisibleSupplementaryElements(ofKind: KsSupplementaryKind.groupHeader)
            .map(\.section)
            .sorted()
    }

    private func headerView(section: Int, in controller: Controller) -> KsHostingSupplementaryView? {
        controller.collectionView.supplementaryView(
            forElementKind: KsSupplementaryKind.groupHeader,
            at: IndexPath(item: 0, section: section)
        ) as? KsHostingSupplementaryView
    }

    private func headerViews(in controller: Controller) -> [KsHostingSupplementaryView] {
        visibleHeaderSections(in: controller).compactMap { headerView(section: $0, in: controller) }
    }

    private func headerHeight(section: Int, in controller: Controller) -> CGFloat {
        controller.compositionalLayout?.unadjustedGroupHeaderAttributes(section: section)?.frame.height ?? -1
    }

    private func headerHeights(in controller: Controller) -> [CGFloat] {
        visibleHeaderSections(in: controller).map { headerHeight(section: $0, in: controller) }
    }

    // 見せている見出しの枠を、表示範囲の上端からの位置で上から順に返す。透明にした塊の見出しは除く。
    private func headerFrames(in controller: Controller) -> [CGRect] {
        headerViews(in: controller)
            .filter { $0.alpha > 0.5 }
            .map { $0.frame.offsetBy(dx: 0, dy: -controller.collectionView.contentOffset.y) }
            .sorted { $0.minY < $1.minY }
    }

    // いちばん上の見出しの上端と、見せている見出しの下端から、すぐ下の行か次の見出しの上端までの距離。
    // 行は、見出しの下端にかかっているか、それより下にある最初のもの。
    private func headerGaps(in controller: Controller) -> (top: CGFloat, below: [String: CGFloat]) {
        let frames = headerFrames(in: controller)
        let offset = controller.collectionView.contentOffset.y
        let rows = controller.collectionView.indexPathsForVisibleItems.sorted().compactMap { indexPath in
            controller.collectionView.cellForItem(at: indexPath).map {
                (id: controller.dataSource.itemIdentifier(for: indexPath)?.value, frame: $0.frame.offsetBy(dx: 0, dy: -offset))
            }
        }
        var below: [String: CGFloat] = [:]
        for (index, header) in frames.enumerated() {
            let row = rows.first { $0.frame.maxY > header.maxY + 0.5 }
            if index + 1 < frames.count, frames[index + 1].minY < row?.frame.minY ?? .infinity {
                below["\(index): 次の見出し"] = frames[index + 1].minY - header.maxY
            } else if let row {
                below["\(index): \(String(describing: row.id))"] = row.frame.minY - header.maxY
            }
        }
        return (frames.first?.minY ?? -1, below)
    }

    // 両方で見えている見出しについて、すぐ下の行が同じ距離にあることを確かめる。
    private func assertGaps(
        _ gaps: (top: CGFloat, below: [String: CGFloat]),
        equal expected: (top: CGFloat, below: [String: CGFloat]),
        _ label: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertEqual(gaps.top, expected.top, accuracy: 0.5, "見出しの上端が動いています (\(label))", file: file, line: line)
        let shared = gaps.below.keys.filter { expected.below[$0] != nil }
        XCTAssertTrue(shared.contains { $0.hasPrefix("0: ") }, "いちばん上の見出しのすぐ下の行が変わっています (\(label)) \(gaps.below) / \(expected.below)", file: file, line: line)
        for key in shared {
            XCTAssertEqual(gaps.below[key]!, expected.below[key]!, accuracy: 0.5, "すぐ下の行が離れています (\(label) / \(key))", file: file, line: line)
        }
    }

    // 見えているすべての見出しの枠が、指定した高さであることを確かめる。
    private func assertHeaders(
        _ height: CGFloat,
        in controller: Controller,
        _ label: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let views = headerViews(in: controller)
        XCTAssertFalse(views.isEmpty, "見出しが見えていません (\(label))", file: file, line: line)
        for view in views {
            XCTAssertEqual(view.frame.height, height, accuracy: 0.5, "枠が中身の高さに合っていません (\(label))", file: file, line: line)
        }
    }

    // 行の上端の、表示範囲の上端からの距離。
    private func rowPosition(_ offset: Int, in controller: Controller) -> CGFloat {
        controller.collectionView.layoutIfNeeded()
        return (Support.itemFrame(offset: offset, in: controller)?.minY ?? -1) - controller.collectionView.contentOffset.y
    }

    private func rowPosition(id: Int, in controller: Controller) -> CGFloat {
        guard let offset = controller.appliedItemIdentifiers.firstIndex(of: AnyHashable(id)) else { return .nan }
        return rowPosition(offset, in: controller)
    }

    // ビューに付いている動きの出発点を、今の値からの差で返す。重ねた動きは足し合わせて描かれる。
    private func animationStarts(of view: UIView, keyPath: String) -> [NSValue] {
        (view.layer.animationKeys() ?? [])
            .compactMap { view.layer.animation(forKey: $0) as? CABasicAnimation }
            .filter { $0.keyPath == keyPath && $0.isAdditive }
            .compactMap { $0.fromValue as? NSValue }
    }
}

private extension KsPagingRow {
    // 0 番と 1 番のグループを 1 つにする、別の取り出し方。
    var groupMergingFirstTwo: Int { group == 1 ? 0 : group }
}

// 一覧の更新を通さずに見出しの高さを変えるためのモデル。
@MainActor
private final class KsGroupHeaderModel: ObservableObject {
    @Published var height: CGFloat = 40
    // グループごとの、見出しが表示された回数。
    var appearCounts: [Int: Int] = [:]
}

private struct KsObservedGroupHeader: View {
    @ObservedObject var model: KsGroupHeaderModel

    var body: some View {
        KsPagingFixedView(text: "内側", height: model.height)
    }
}

private struct KsCountingGroupHeader: View {
    let model: KsGroupHeaderModel
    let group: Int
    let height: CGFloat

    var body: some View {
        KsPagingFixedView(text: "数える", height: height)
            .onAppear { model.appearCounts[group, default: 0] += 1 }
    }
}
#endif
