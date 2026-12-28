#if canImport(UIKit)
import SwiftUI
import UIKit
import XCTest
@_spi(KsMeasurement) @testable import KsCollectionView

/// ルートのヘッダー / フッターの中身の高さが表示中に変わったとき、枠が中身を外さずに新しい高さへ合い、
/// 表示位置が決まりどおりに保たれることを実レイアウトの上で確かめる。
///
/// 表示位置の決まりは、ヘッダーが少しでも見えていれば動かさず、表示範囲の上に出ていれば見えている先頭の行を保つ。
@MainActor
final class KsRootSupplementaryHeightTests: XCTestCase {
    private typealias Support = KsPagingTestSupport
    private static let size = CGSize(width: 390, height: 800)
    private static let rowHeight: CGFloat = 44

    // MARK: - ヘッダー

    func test見えているヘッダーの高さが変わると表示位置を動かさずに行を押す() async {
        let grid = KsCollectionLayout.grid(columns: .fixed(2))
        let cases: [(layout: KsCollectionLayout, from: CGFloat, to: CGFloat, offset: CGFloat)] = [
            (.list, 40, 140, 0), (.list, 40, 140, 20), (.list, 140, 40, 0), (.list, 140, 40, 20),
            (.list, 40, 0, 0), (.list, 0, 40, 0), (grid, 40, 140, 20),
        ]
        for (layout, from, to, offset) in cases {
            let label = "\(layout.kind) \(from) → \(to) / 表示位置 \(offset)"
            let controller = makeController(header: from, layout: layout)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            Support.scroll(controller, to: offset)
            await Support.settleLayout(controller)

            controller.update(configuration: makeConfiguration(header: to, layout: layout))
            await Support.settleLayout(controller)
            XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, to, accuracy: 0.5, "枠が中身の高さに合っていません (\(label))")
            XCTAssertEqual(controller.collectionView.contentOffset.y, offset, accuracy: 0.5, "表示位置が動いています (\(label))")
            XCTAssertEqual(Support.itemFrame(offset: 0, in: controller)?.minY ?? -1, to, accuracy: 0.5, "行がヘッダーの下にありません (\(label))")
        }
    }

    func test折り返して伸びた文がすべて入る高さになる() async {
        let long = String(repeating: "ログインの期限が切れました。もう一度ログインしてください。", count: 6)
        // 上の内側余白が同時に変わる更新では中身が作り直される。その場合も折り返した後の高さになること。
        for top in [CGFloat(0), 20] {
            let controller = KsCollectionViewController(configuration: makeConfiguration(header: { Text("短い文") }))
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            await Support.settleLayout(controller)
            let before = headerFrame(in: controller)?.height ?? -1

            controller.update(configuration: makeConfiguration(top: top, header: { Text(long) }))
            await Support.settleLayout(controller)
            // 同じ文を最初から表示した一覧の高さを正とする。
            let reference = KsCollectionViewController(configuration: makeConfiguration(top: top, header: { Text(long) }))
            let referenceWindow = Support.show(reference, size: Self.size)
            defer { referenceWindow.isHidden = true }
            await Support.waitForItems(50, in: reference)
            await Support.settleLayout(reference)
            let expected = headerFrame(in: reference)?.height ?? -1
            XCTAssertGreaterThan(expected, before + top + 20, "折り返す文になっていません (余白 \(top))")
            XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, expected, accuracy: 0.5, "余白 \(top)")
        }
    }

    func test配置や余白と同時にヘッダーの高さが変わっても表示位置を動かさない() async {
        let spaced = KsCollectionLayout.list(rowSpacing: 8)
        for (layout, top, offset) in [(spaced, CGFloat(0), CGFloat(0)), (spaced, 0, 20), (.list, 30, 0)] {
            let label = "余白 \(top) / 表示位置 \(offset)"
            let controller = makeController(header: 40)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            Support.scroll(controller, to: offset)
            await Support.settleLayout(controller)

            controller.update(configuration: makeConfiguration(layout: layout, top: top) {
                KsPagingFixedView(text: "ヘッダー", height: 140)
            })
            await Support.settleLayout(controller)
            XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, 140 + top, accuracy: 0.5, label)
            XCTAssertEqual(controller.collectionView.contentOffset.y, offset, accuracy: 0.5, "表示位置が動いています (\(label))")
        }
    }

    func test画面の外のヘッダーの高さが変わっても見えている先頭の行を保つ() async {
        let controller = makeController(header: 40)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(50, in: controller)
        Support.scroll(controller, to: 400)
        await Support.settleLayout(controller)
        let before = rowPositionOnScreen(9, in: controller)

        controller.update(configuration: makeConfiguration(header: 140))
        await Support.settleLayout(controller)
        XCTAssertEqual(rowPositionOnScreen(9, in: controller), before, accuracy: 0.5, "見えている行が動いています")

        // 先頭へ戻ると、新しい高さで測られている。
        Support.scroll(controller, to: 0)
        await Support.settleLayout(controller)
        XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, 140, accuracy: 0.5)
        XCTAssertEqual(Support.itemFrame(offset: 0, in: controller)?.minY ?? -1, 140, accuracy: 0.5)
    }

    func test表示範囲を出たばかりでビューが残るヘッダーでも見えている先頭の行を保つ() async {
        for (from, to) in [(40.0, 140.0), (140, 40)] {
            let controller = makeController(header: from)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            await Support.settleLayout(controller)
            // レイアウトを確定させずに送ると、ヘッダーは表示範囲の外でもビューが残っている。
            controller.collectionView.contentOffset.y = 400
            XCTAssertFalse(controller.collectionView.visibleSupplementaryViews(ofKind: KsSupplementaryKind.rootHeader).isEmpty)
            let before = rowPositionOnScreen(9, in: controller)

            controller.update(configuration: makeConfiguration(header: to))
            await Support.settleLayout(controller)
            XCTAssertEqual(rowPositionOnScreen(9, in: controller), before, accuracy: 0.5, "見えている行が動いています (\(from) → \(to))")

            Support.scroll(controller, to: 0)
            await Support.settleLayout(controller)
            XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, to, accuracy: 0.5, "\(from) → \(to)")
        }
    }

    func test項目が無い一覧でもヘッダーの枠が測り直される() async {
        let controller = makeController(header: 40, count: 0)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.settleLayout(controller)

        controller.update(configuration: makeConfiguration(header: 200, count: 0))
        await Support.settleLayout(controller)
        XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, 200, accuracy: 0.5)
    }

    func test項目や配置の変化と同時にヘッダーの高さが変わっても表示位置を動かさない() async {
        let grid = KsCollectionLayout.grid(columns: .fixed(2))
        let spaced = KsCollectionLayout.list(rowSpacing: 8)
        // 変化の内容・新しい layout・新しい件数・先頭の項目の内容 (`group`)。グループの宣言が無いため `group` は
        // 項目の内容の変化としてだけ効く。
        let changes: [(name: String, layout: KsCollectionLayout, count: Int, content: Int)] = [
            ("項目の内容", .list, 50, 1), ("項目の追加", .list, 60, 0), ("項目の削除", .list, 45, 0),
            ("リスト → グリッド", grid, 50, 0), ("行間と項目の追加", spaced, 60, 0),
        ]
        for change in changes {
            for (from, to) in [(CGFloat(40), CGFloat(140)), (140, 40)] {
                let label = "\(change.name) / \(from) → \(to)"
                let controller = makeController(header: from)
                let window = Support.show(controller, size: Self.size)
                defer { window.isHidden = true }
                await Support.waitForItems(50, in: controller)
                // ヘッダーが途中まで隠れた位置。
                Support.scroll(controller, to: 20)
                await Support.settleLayout(controller)

                var configuration = makeConfiguration(header: to, layout: change.layout, count: change.count)
                configuration.items[0].group = change.content
                controller.update(configuration: configuration)
                await Support.waitForItems(change.count, in: controller)
                await Support.settleLayout(controller)
                XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, to, accuracy: 0.5, label)
                XCTAssertEqual(Support.itemFrame(offset: 0, in: controller)?.minY ?? -1, to, accuracy: 0.5, label)
                XCTAssertEqual(controller.collectionView.contentOffset.y, 20, accuracy: 0.5, "表示位置が動いています (\(label))")
            }
        }
    }

    func test中身がモデルを観測していても項目の追加と同時の変化で表示位置を動かさない() async {
        for (from, to) in [(CGFloat(40), CGFloat(140)), (140, 40)] {
            let label = "\(from) → \(to)"
            let model = KsHeightModel()
            model.height = from
            let content = { KsObservedHeightView(model: model) }
            let controller = KsCollectionViewController(configuration: makeConfiguration(header: content))
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            Support.scroll(controller, to: 20)
            await Support.settleLayout(controller)

            // モデルの変化が中身に反映される前に、一覧の更新を届ける。
            model.height = to
            controller.update(configuration: makeConfiguration(count: 60, header: content))
            await Support.waitForItems(60, in: controller)
            await Support.settleLayout(controller)
            XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, to, accuracy: 0.5, label)
            XCTAssertEqual(controller.collectionView.contentOffset.y, 20, accuracy: 0.5, "表示位置が動いています (\(label))")
        }
    }

    func test末尾へ留めるかはヘッダーの高さが変わる前の表示位置で決まる() async {
        // 16 行 (704pt) は、ヘッダーが 140pt なら表示範囲 (800pt) より長く、40pt なら収まる。
        let cases: [(from: CGFloat, to: CGFloat, offset: CGFloat, count: Int, keepsBottom: Bool)] = [
            // 末尾が見えていなければ、縮んで収まっても末尾へ送らない。
            (140, 40, 0, 60, false), (140, 40, 20, 60, false),
            // 全体が見えていれば末尾にもいるため、足した分が 1 画面に収まるなら、伸びて収まらなくなっても末尾に留める。
            // 1 画面を超えて足したら、先頭のままにする。
            (40, 140, 0, 20, true), (40, 140, 0, 60, false),
            // 末尾にいれば、縮んでも新しい末尾に留める。
            (140, 40, 44, 60, true),
        ]
        for (from, to, offset, count, keepsBottom) in cases {
            let label = "\(from) → \(to) / 表示位置 \(offset) / \(count) 件"
            let controller = makeController(header: from, count: 16)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(16, in: controller)
            Support.scroll(controller, to: offset)
            await Support.settleLayout(controller)

            controller.update(configuration: makeConfiguration(header: to, count: count))
            await Support.waitForItems(count, in: controller)
            await Support.settleLayout(controller)
            let position = controller.collectionView.contentOffset.y
            if keepsBottom {
                XCTAssertEqual(position, Support.bottomOffset(in: controller), accuracy: 0.5, "末尾に留まっていません (\(label))")
            } else {
                // 縮んだ内容がいったん画面に収まるため、iOS 17 では先頭まで戻ることがある。
                XCTAssertLessThanOrEqual(position, offset + 0.5, "末尾へ送られています (\(label))")
            }
        }
    }

    func test末尾にいればヘッダーが縮んで収まり両端に項目が入っても末尾に留まる() async {
        // 16 行 (704pt) は、ヘッダーが 140pt なら表示範囲 (800pt) より長く、40pt なら収まる。縮んだ後の内容で
        // 判定すると先頭にもいることになり、先頭への挿入が先に当たって先頭を表示してしまう。
        let cases: [(label: String, ids: [Int])] = [
            ("先頭と末尾の両方に足す", Array(1000..<1005) + Array(0..<60)),
            ("全部を差し替える", Array(1000..<1060)),
        ]
        for (label, ids) in cases {
            let controller = makeController(header: 140, count: 16)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(16, in: controller)
            Support.scroll(controller, to: 44)
            await Support.settleLayout(controller)
            XCTAssertEqual(Support.bottomOffset(in: controller), 44, accuracy: 0.5, "元の位置が末尾ではありません (\(label))")

            var configuration = makeConfiguration(header: 40)
            configuration.items = ids.map { KsPagingRow(id: $0) }
            controller.update(configuration: configuration)
            await Support.waitForItems(ids.count, in: controller)
            await Support.settleLayout(controller)
            XCTAssertEqual(
                controller.collectionView.contentOffset.y,
                Support.bottomOffset(in: controller),
                accuracy: 0.5,
                "末尾に留まっていません (\(label))"
            )
        }
    }

    func testヘッダーが縮んで内容が短くなると表示位置が新しい末尾に収まる() async {
        // 12 行 (528pt) + ヘッダー 400pt は表示範囲 (800pt) より長く、ヘッダーが 40pt になると短くなる。
        let controller = makeController(header: 400, count: 12)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(12, in: controller)
        await Support.scrollToBottom(controller)
        XCTAssertGreaterThan(controller.collectionView.contentOffset.y, 100)

        controller.update(configuration: makeConfiguration(header: 40, count: 12))
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5, "内容の末尾の下に空白が残っています")
    }

    // MARK: - フッター

    func test末尾を表示したままフッターの高さが変わると枠が測り直される() async {
        for paging in [false, true] {
            let controller = KsCollectionViewController(configuration: makeConfiguration(footer: 30, paging: paging))
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            await Support.scrollToBottom(controller)
            let bottom = controller.collectionView.contentOffset.y

            controller.update(configuration: makeConfiguration(footer: 130, paging: paging))
            await Support.settleLayout(controller)
            XCTAssertEqual(Support.rootFooterFrame(in: controller)?.height ?? -1, 130, accuracy: 0.5, "枠が伸びていません (ページング \(paging))")
            XCTAssertEqual(controller.collectionView.contentOffset.y, bottom, accuracy: 0.5, "表示位置が動いています (ページング \(paging))")

            await Support.scrollToBottom(controller)
            controller.update(configuration: makeConfiguration(footer: 30, paging: paging))
            await Support.settleLayout(controller)
            XCTAssertEqual(Support.rootFooterFrame(in: controller)?.height ?? -1, 30, accuracy: 0.5, "枠が縮んでいません (ページング \(paging))")
            XCTAssertEqual(controller.collectionView.contentOffset.y, bottom, accuracy: 0.5, "新しい末尾に収まっていません (ページング \(paging))")
        }
    }

    // MARK: - 中身の保持と測り直しの条件

    func test測り直しても中身のビューを外さず内側の状態を保つ() async {
        let model = KsHeightModel()
        func configuration(_ height: CGFloat) -> KsCollectionConfiguration<KsPagingRow> {
            makeConfiguration(header: { KsCountingHeader(model: model, height: height) })
        }
        let controller = KsCollectionViewController(configuration: configuration(40))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(50, in: controller)
        await Support.settleLayout(controller)
        let hosted = headerView(in: controller)?.hostedContentView
        XCTAssertNotNil(hosted)
        XCTAssertEqual(model.appearCount, 1)

        controller.update(configuration: configuration(140))
        await Support.settleLayout(controller)
        XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, 140, accuracy: 0.5)
        XCTAssertTrue(headerView(in: controller)?.hostedContentView === hosted, "中身のビューが作り直されています")
        XCTAssertEqual(model.appearCount, 1, "中身が外れて表示し直されています")
    }

    func test一覧の更新が届かない内側の変化でも枠が測り直される() async {
        for usesFooter in [false, true] {
            let model = KsHeightModel()
            let content = { KsObservedHeightView(model: model) }
            let controller = KsCollectionViewController(
                configuration: usesFooter ? makeConfiguration(footer: content) : makeConfiguration(header: content)
            )
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            await Support.settleLayout(controller)
            if usesFooter {
                await Support.scrollToBottom(controller)
            }

            func frameHeight() -> CGFloat {
                (usesFooter ? Support.rootFooterFrame(in: controller) : headerFrame(in: controller))?.height ?? -1
            }
            for round in 1...24 {
                let height: CGFloat = round.isMultiple(of: 2) ? 60 : 140
                model.height = height
                await Support.waitUntil(
                    "内側の変化への追従 (フッター \(usesFooter)、\(round) 回目)",
                    value: frameHeight
                ) {
                    abs($0 - height) < 0.5
                }
                // 1 度追従しなくなったら、残りの回も期限まで待つことになるため、そこでやめる。
                guard abs(frameHeight() - height) < 0.5 else { return }
            }
        }
    }

    func test更新がくり返し届いても高さの変化に追従し続ける() async {
        // 包む側のビューの測定は、更新が重なると前の高さを返し続けることがある (iOS 27.0)。
        let controller = makeController(header: 40)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(50, in: controller)
        await Support.settleLayout(controller)

        for round in 1...20 {
            let height: CGFloat = round.isMultiple(of: 2) ? 40 : 140
            controller.update(configuration: makeConfiguration(header: height))
            controller.collectionView.layoutIfNeeded()
            await Support.yield(for: .milliseconds(20))
            XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, height, accuracy: 0.5, "\(round) 回目の変化に追従していません")
        }
        // 高さの変わらない更新だけが重なった後の変化にも追従すること。
        for _ in 0..<30 {
            controller.update(configuration: makeConfiguration(header: 40))
            controller.collectionView.layoutIfNeeded()
            await Support.yield(for: .milliseconds(20))
        }
        controller.update(configuration: makeConfiguration(header: 140))
        await Support.settleLayout(controller)
        XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, 140, accuracy: 0.5, "変わらない更新の後の変化に追従していません")
    }

    func test高さが変わらない更新では測り直さない() async {
        let controller = makeController(header: 40)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(50, in: controller)
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.rootSupplementaryRemeasureCount, 0)

        for _ in 0..<3 {
            controller.update(configuration: makeConfiguration(header: 40))
        }
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.rootSupplementaryRemeasureCount, 0, "高さが変わらないのに測り直しています")

        controller.update(configuration: makeConfiguration(header: 80))
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.rootSupplementaryRemeasureCount, 1, "1 回の変化で測り直す回数が 1 回ではありません")
    }

    func test2つ以上のViewを並べた中身は包まずに渡したときと同じ高さになる() async {
        // 中身を包む View が、2 つ以上の View の並びと間隔を変えないこと。
        let controller = KsCollectionViewController(configuration: makeConfiguration(header: { Self.twoViews }))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await Support.waitForItems(50, in: controller)
        await Support.settleLayout(controller)
        let plain = UIHostingConfiguration { AnyView(Self.twoViews) }.margins(.all, 0).makeContentView()
        let expected = plain.systemLayoutSizeFitting(
            CGSize(width: Self.size.width, height: 0),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        XCTAssertGreaterThan(expected, 60)
        XCTAssertEqual(headerFrame(in: controller)?.height ?? -1, expected, accuracy: 0.5)
    }

    // MARK: - 部品

    @ViewBuilder
    private static var twoViews: some View {
        Text("1 つめ").frame(height: 30)
        Text("2 つめ").frame(height: 30)
    }

    private func headerFrame(in controller: KsCollectionViewController<KsPagingRow>) -> CGRect? {
        controller.collectionView.collectionViewLayout.layoutAttributesForSupplementaryView(
            ofKind: KsSupplementaryKind.rootHeader,
            at: IndexPath(index: 0)
        )?.frame
    }

    private func headerView(in controller: KsCollectionViewController<KsPagingRow>) -> KsHostingSupplementaryView? {
        controller.collectionView.visibleSupplementaryViews(ofKind: KsSupplementaryKind.rootHeader)
            .compactMap { $0 as? KsHostingSupplementaryView }
            .first
    }

    // 行の上端の、表示範囲の上端からの距離。
    private func rowPositionOnScreen(_ row: Int, in controller: KsCollectionViewController<KsPagingRow>) -> CGFloat {
        (Support.itemFrame(offset: row, in: controller)?.minY ?? -1) - controller.collectionView.contentOffset.y
    }

    private func makeController(
        header: CGFloat,
        layout: KsCollectionLayout = .list,
        count: Int = 50
    ) -> KsCollectionViewController<KsPagingRow> {
        KsCollectionViewController(configuration: makeConfiguration(header: header, layout: layout, count: count))
    }

    private func makeConfiguration(
        header: CGFloat,
        layout: KsCollectionLayout = .list,
        count: Int = 50
    ) -> KsCollectionConfiguration<KsPagingRow> {
        makeConfiguration(layout: layout, count: count, header: { KsPagingFixedView(text: "ヘッダー", height: header) })
    }

    private func makeConfiguration<Header: View>(
        layout: KsCollectionLayout = .list,
        count: Int = 50,
        top: CGFloat = 0,
        @ViewBuilder header: @escaping () -> Header
    ) -> KsCollectionConfiguration<KsPagingRow> {
        withoutSeparators(makeView(layout: layout, count: count, top: top).header(header))
    }

    private func makeConfiguration(footer: CGFloat, paging: Bool) -> KsCollectionConfiguration<KsPagingRow> {
        var view = makeView(layout: .list, count: 50).footer { KsPagingFixedView(text: "フッター", height: footer) }
        if paging {
            // 終端にして次ページ要求と表示を出さない (枠だけを置く)。
            view = view.paging(.endReached) {}
        }
        return withoutSeparators(view)
    }

    private func makeConfiguration<Footer: View>(
        @ViewBuilder footer: @escaping () -> Footer
    ) -> KsCollectionConfiguration<KsPagingRow> {
        withoutSeparators(makeView(layout: .list, count: 50).footer(footer))
    }

    private func makeView(
        layout: KsCollectionLayout,
        count: Int,
        top: CGFloat = 0
    ) -> KsCollectionView<KsPagingRow> {
        KsCollectionView(
            (0..<count).map { KsPagingRow(id: $0) },
            layout: layout,
            contentPadding: EdgeInsets(top: top, leading: 0, bottom: 0, trailing: 0)
        ) { row in
            KsPagingFixedView(text: "\(row.id)", height: Self.rowHeight)
        }
    }

    private func withoutSeparators(_ view: KsCollectionView<KsPagingRow>) -> KsCollectionConfiguration<KsPagingRow> {
        var configuration = view.configuration
        configuration.showsSeparators = false
        return configuration
    }
}

// 一覧の更新を通さずに中身の高さを変えるためのモデル。
@MainActor
private final class KsHeightModel: ObservableObject {
    @Published var height: CGFloat = 40
    var appearCount = 0
}

private struct KsObservedHeightView: View {
    @ObservedObject var model: KsHeightModel

    var body: some View {
        KsPagingFixedView(text: "内側", height: model.height)
    }
}

// 表示し直された回数を数える中身。
private struct KsCountingHeader: View {
    let model: KsHeightModel
    let height: CGFloat

    var body: some View {
        KsPagingFixedView(text: "数える", height: height)
            .onAppear { model.appearCount += 1 }
    }
}
#endif
