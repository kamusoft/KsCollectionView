#if canImport(UIKit)
import SwiftUI
import UIKit
import XCTest
@_spi(KsMeasurement) @testable import KsCollectionView

/// 項目が 0 件のときのページングの表示が、ルートのヘッダーとフッターの間に中身の一部として置かれ、
/// 切り替わりと大きさの変化に追従することを確かめる (core/ADR-0039)。
///
/// 一覧は幅 390・高さ 800。0 件の表示の高さは、指定しなければ 60。
@MainActor
final class KsEmptyDisplayTests: XCTestCase {
    private typealias Support = KsPagingTestSupport
    private static let size = CGSize(width: 390, height: 800)
    private static let rowHeight: CGFloat = 80
    private static let displayHeight: CGFloat = 60
    private static let footerHeight: CGFloat = 50

    // MARK: - 置き場の計算

    func test置き場はヘッダーとフッターの有無と残りの高さで決まる() {
        typealias Placement = KsEmptyDisplayPlacement
        func edge(_ height: CGFloat, _ isDeclared: Bool, _ safeArea: CGFloat) -> Placement.Edge {
            Placement.Edge(height: height, padding: isDeclared ? 0 : height, isDeclared: isDeclared, safeArea: safeArea)
        }
        // 一覧の高さは 800。上の枠・下の枠・表示の高さ・空ける高さ・表示の上端。
        let cases: [(name: String, header: Placement.Edge, footer: Placement.Edge, display: CGFloat, slot: CGFloat, top: CGFloat)] = [
            ("ヘッダーもフッターも無し", edge(0, false, 0), edge(0, false, 0), 60, 800, 370),
            ("無し・安全領域", edge(0, false, 60), edge(0, false, 40), 60, 800, 380),
            ("無し・余白では動かない", edge(200, false, 60), edge(0, false, 40), 60, 600, 380),
            ("無し・安全領域の間にちょうど収まる", edge(0, false, 60), edge(0, false, 40), 700, 800, 60),
            ("無し・収まらない", edge(0, false, 60), edge(0, false, 40), 900, 1_000, 60),
            ("無し・収まらず余白が安全領域より大きい", edge(100, false, 60), edge(90, false, 40), 900, 900, 100),
            ("低いヘッダーだけ", edge(100, true, 60), edge(0, false, 40), 60, 700, 400),
            ("低いヘッダーだけ・下の余白", edge(100, true, 60), edge(90, false, 40), 60, 610, 375),
            ("低いヘッダーとフッター", edge(100, true, 60), edge(50, true, 40), 60, 650, 395),
            ("フッターだけ", edge(0, false, 60), edge(50, true, 40), 60, 750, 375),
            ("安全領域より低いヘッダー", edge(10, true, 60), edge(50, true, 40), 60, 740, 375),
            ("残りにちょうど収まる", edge(690, true, 60), edge(50, true, 40), 60, 60, 690),
            ("残りに収まらない", edge(700, true, 60), edge(50, true, 40), 60, 60, 700),
            ("残りはあるが下端の安全領域に掛かる", edge(710, true, 60), edge(0, false, 40), 60, 100, 710),
            ("一覧より高いヘッダー", edge(1_000, true, 60), edge(50, true, 40), 60, 60, 1_000),
            ("中身の無い表示", edge(100, true, 60), edge(50, true, 40), 0, 650, 425),
        ]
        for value in cases {
            let placement = Placement(
                containerHeight: 800,
                header: value.header,
                footer: value.footer,
                displayHeight: value.display
            )
            XCTAssertEqual(placement.slotHeight, value.slot, accuracy: 0.01, "空ける高さ (\(value.name))")
            XCTAssertEqual(placement.displayTop, value.top, accuracy: 0.01, "表示の上端 (\(value.name))")
        }
    }

    // MARK: - 一覧の中の置き場

    func test表示はヘッダーとフッターの間に置かれフッターは下端まで下がる() async {
        for header in [nil, 100, 1_000] as [CGFloat?] {
            for footer in [false, true] {
                let controller = makeController(header: header, footer: footer, state: .idle)
                let window = Support.show(controller, size: Self.size)
                defer { window.isHidden = true }
                let safeArea = controller.collectionView.safeAreaInsets
                XCTAssertGreaterThan(safeArea.top, 0, "表示先が上端の安全領域を持っていません")

                let headerBottom = header ?? 0
                let footerHeight = footer ? Self.footerHeight : 0
                let isTall = headerBottom > Self.size.height
                // 出す表示が無い状態をはさみ、3 つの表示を順に出す。
                for state in [KsPagingState.idle, .appending, .failed, .endReached, .refreshing, .idle] {
                    let label = "ヘッダー \(headerBottom) / フッター \(footer) / \(state)"
                    controller.update(configuration: makeConfiguration(header: header, footer: footer, state: state))
                    if state == .idle {
                        await waitForFooter(top: headerBottom, in: controller, label)
                        XCTAssertNil(displayFrame(in: controller), "0 件の表示が出ています (\(label))")
                        continue
                    }
                    let areaTop = max(headerBottom, safeArea.top)
                    let areaBottom = Self.size.height - (footer ? footerHeight : safeArea.bottom)
                    let top = isTall ? headerBottom : (areaTop + areaBottom - Self.displayHeight) / 2
                    await waitForDisplay(top: top, in: controller, label)
                    let trailing = footer ? 0 : safeArea.bottom
                    let footerTop = isTall
                        ? headerBottom + Self.displayHeight + trailing
                        : Self.size.height - footerHeight
                    await waitForFooter(top: footerTop, in: controller, label)
                    XCTAssertEqual(
                        controller.collectionView.contentSize.height,
                        isTall ? footerTop + footerHeight : Self.size.height,
                        accuracy: 0.5,
                        "内容の長さ (\(label))"
                    )
                }
            }
        }
    }

    func test差し替えていない失敗と空は場所を取らず中身の無い差し替えは場所を取る() async {
        for substitutes in [false, true] {
            for state in [KsPagingState.idle, .failed, .endReached] {
                var view = KsCollectionView([KsPagingRow](), layout: .list) { _ in KsPagingFixedView(text: "", height: 1) }
                    .paging(state) {}
                    .header { KsPagingLabeledView(label: "ヘッダー", height: 100) }
                    .footer { KsPagingLabeledView(label: "フッター", height: Self.footerHeight) }
                if substitutes {
                    view = view.pagingFailedPlaceholder { _ in EmptyView() }.pagingEmptyPlaceholder { EmptyView() }
                }
                let controller = KsCollectionViewController(configuration: view.configuration)
                let window = Support.show(controller, size: Self.size)
                defer { window.isHidden = true }
                let takesSpace = substitutes && state != .idle
                await waitForFooter(top: takesSpace ? 750 : 100, in: controller, "\(state) / 差し替え \(substitutes)")
            }
        }
    }

    // 内側余白の分だけの空の枠と重なっても、0 件の表示が操作を受ける。
    func test余白の枠と重なった表示も押せる() async {
        for (top, bottom) in [(CGFloat(500), CGFloat(0)), (0, 500)] {
            let controller = makeController(state: .failed)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            controller.update(configuration: makeConfiguration(state: .failed, top: top, bottom: bottom))
            let safeArea = controller.collectionView.safeAreaInsets
            let middle = (safeArea.top + Self.size.height - safeArea.bottom) / 2
            await waitForDisplay(top: middle - Self.displayHeight / 2, in: controller, "余白 \(top) / \(bottom)")
            let hit = window.hitTest(CGPoint(x: 195, y: middle), with: nil)
            let placeholder = controller.pagingPlaceholderView
            XCTAssertTrue(
                hit.map { view in placeholder.map { view.isDescendant(of: $0) } ?? false } ?? false,
                "0 件の表示に当たりません (余白 \(top) / \(bottom)): \(String(describing: hit))"
            )
        }
    }

    func test高いヘッダーの下の表示とフッターは末尾までスクロールすると見える() async {
        let controller = makeController(header: 1_000, footer: true, state: .failed)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForDisplay(top: 1_000, in: controller, "はじめ")
        await Support.scrollToBottom(controller)
        let visible = controller.collectionView.bounds
        XCTAssertTrue(visible.contains(displayFrame(in: controller) ?? .null), "表示の全体が見えません")
        guard let footerView = Support.rootFooterView(in: controller) else {
            XCTFail("フッターがありません")
            return
        }
        XCTAssertTrue(visible.insetBy(dx: 0, dy: -0.5).contains(footerView.frame), "フッターの全体が見えません: \(footerView.frame)")
        XCTAssertEqual(footerView.frame.minY, 1_000 + Self.displayHeight, accuracy: 0.5)
    }

    func testヘッダーもフッターも無い一覧では余白で動かず収まらない表示はスクロールで全体が見える() async {
        let controller = makeController(state: .endReached)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        let safeArea = controller.collectionView.safeAreaInsets
        let centered = (safeArea.top + Self.size.height - safeArea.bottom - Self.displayHeight) / 2
        for (top, bottom) in [(CGFloat(0), CGFloat(0)), (120, 0), (0, 200)] {
            let label = "余白 \(top) / \(bottom)"
            controller.update(configuration: makeConfiguration(state: .endReached, top: top, bottom: bottom))
            await waitForDisplay(top: centered, in: controller, label)
            XCTAssertEqual(controller.collectionView.contentSize.height, Self.size.height, accuracy: 0.5, label)
        }

        controller.update(configuration: makeConfiguration(state: .endReached, displayHeight: 1_200))
        await waitForDisplay(top: safeArea.top, height: 1_200, in: controller, "収まらない表示")
        await Support.scrollToBottom(controller)
        XCTAssertEqual(
            controller.collectionView.contentSize.height,
            safeArea.top + 1_200 + safeArea.bottom,
            accuracy: 0.5,
            "表示の終わりが安全領域に隠れます"
        )
    }

    // MARK: - 大きさの変化

    func testヘッダーの高さの変化に追従しヘッダーの中身を作り直さない() async {
        let model = KsEmptyDisplayHeightModel()
        model.height = 100
        let controller = KsCollectionViewController(
            configuration: makeConfiguration(footer: true, state: .failed, headerContent: { KsEmptyDisplayObservedView(model: model, label: "ヘッダー") })
        )
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        let centered = { (header: CGFloat) in (header + Self.size.height - Self.footerHeight - Self.displayHeight) / 2 }
        await waitForDisplay(top: centered(100), in: controller, "はじめ")
        let hosted = headerView(in: controller)?.hostedContentView
        XCTAssertNotNil(hosted)

        // ヘッダーの内側の状態だけで変える。
        for (height, top) in [(CGFloat(300), centered(300)), (1_000, 1_000), (100, centered(100))] {
            model.height = height
            await waitForDisplay(top: top, in: controller, "内側の状態で \(height)")
        }
        // 一覧の更新で変える。
        for (height, top) in [(CGFloat(300), centered(300)), (1_000, 1_000), (100, centered(100))] {
            model.height = height
            controller.update(configuration: makeConfiguration(
                footer: true,
                state: .failed,
                headerContent: { KsEmptyDisplayObservedView(model: model, label: "ヘッダー") }
            ))
            await waitForDisplay(top: top, in: controller, "更新で \(height)")
        }
        XCTAssertTrue(hosted === headerView(in: controller)?.hostedContentView, "ヘッダーの中身を作り直しています")
    }

    func test表示が内側の状態で高さを変えると新しい高さで真ん中に置き直す() async {
        let model = KsEmptyDisplayHeightModel()
        model.height = 60
        let controller = KsCollectionViewController(configuration: makeConfiguration(
            header: 100,
            footer: true,
            state: .failed,
            displayContent: { KsEmptyDisplayObservedView(model: model, label: "失敗 (0 件)") }
        ))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        for height in [CGFloat(60), 300, 900, 60] {
            model.height = height
            let fits = height < 650
            await waitForDisplay(top: fits ? 100 + (650 - height) / 2 : 100, height: height, in: controller, "高さ \(height)")
            await waitForFooter(top: fits ? 750 : 100 + height, in: controller, "高さ \(height)")
        }
    }

    func testフッターが内側の状態で高さを変えると下端に揃え直す() async {
        let model = KsEmptyDisplayHeightModel()
        model.height = 50
        let controller = KsCollectionViewController(configuration: makeConfiguration(
            header: 100,
            state: .failed,
            footerContent: { KsEmptyDisplayObservedView(model: model, label: "フッター") }
        ))
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        for height in [CGFloat(50), 200, 50] {
            model.height = height
            await waitForFooter(top: 800 - height, in: controller, "フッター \(height)")
            await waitForDisplay(top: (100 + 800 - height - 60) / 2, in: controller, "フッター \(height)")
        }
    }

    func test一覧の大きさと余白の変化に追従する() async {
        let controller = makeController(header: 100, footer: true, state: .endReached)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForDisplay(top: 395, in: controller, "はじめ")

        window.frame.size = CGSize(width: 800, height: 390)
        await waitForFooter(top: 340, in: controller, "回転")
        await waitForDisplay(top: 190, in: controller, "回転")
        XCTAssertEqual(displayFrame(in: controller)?.midX ?? 0, 400, accuracy: 0.5)
        window.frame.size = Self.size
        await waitForDisplay(top: 395, in: controller, "戻す")

        // 上下の余白は、ヘッダーの上とフッターの下に入る。
        controller.update(configuration: makeConfiguration(header: 100, footer: true, state: .endReached, top: 20, bottom: 80))
        await waitForDisplay(top: 120 + (550 - 60) / 2, in: controller, "余白")
        await waitForFooter(top: 670, in: controller, "余白")
    }

    // MARK: - 切り替わり

    func test状態だけの変化ではスクロールした位置を保ち短くなったら末尾に収める() async {
        let controller = makeController(header: 1_000, footer: true, state: .failed)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForDisplay(top: 1_000, in: controller, "はじめ")
        Support.scroll(controller, to: 150)
        for state in [KsPagingState.appending, .endReached, .idle, .failed] {
            controller.update(configuration: makeConfiguration(header: 1_000, footer: true, state: state))
            await waitForFooter(top: state == .idle ? 1_000 : 1_060, in: controller, "\(state)")
            XCTAssertEqual(controller.collectionView.contentOffset.y, 150, accuracy: 0.5, "位置が動いています (\(state))")
        }

        await Support.scrollToBottom(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 310, accuracy: 0.5)
        controller.update(configuration: makeConfiguration(header: 1_000, footer: true, state: .idle))
        await waitForFooter(top: 1_000, in: controller, "末尾で表示が消える")
        await Support.waitUntil("末尾に収まる", value: { controller.collectionView.contentOffset.y }) { abs($0 - 250) < 0.5 }
    }

    func test状態だけの変化ではフッターは途中の位置を経ずに移る() async {
        let controller = makeController(header: 100, footer: true, state: .idle)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForFooter(top: 100, in: controller, "はじめ")
        for state in [KsPagingState.appending, .idle, .failed, .endReached, .idle] {
            let before = Support.rootFooterFrame(in: controller)?.minY ?? -1
            controller.update(configuration: makeConfiguration(header: 100, footer: true, state: state))
            let expected: CGFloat = state == .idle ? 100 : 750
            let positions = await recordPositions(until: expected) {
                Support.rootFooterView(in: controller)?.layer.presentation()?.frame.minY
            }
            XCTAssertTrue(
                positions.allSatisfy { abs($0 - expected) < 0.5 || abs($0 - before) < 0.5 },
                "途中の位置を通っています (\(state)): \(positions)"
            )
        }
    }

    // 取り直しの結果が 0 件のままでも、項目がある一覧と同じく先頭を表示する (core/ADR-0021)。
    func test0件のまま取り直しが終わると先頭を表示する() async {
        let controller = makeController(header: 1_000, footer: true, state: .refreshing)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForFooter(top: 1_060, in: controller, "はじめ")
        await Support.scrollToBottom(controller)
        controller.update(configuration: makeConfiguration(header: 1_000, footer: true, state: .endReached))
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5)
    }

    func test0件から項目が届くと先頭では先頭のまま下では位置を保つ() async {
        for (header, offset) in [(CGFloat(100), CGFloat(0)), (1_000, 0), (1_000, 310)] {
            let label = "ヘッダー \(header) / 位置 \(offset)"
            let controller = makeController(header: header, footer: true, state: .failed)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await waitForFooter(top: header < 800 ? 750 : 1_060, in: controller, label)
            Support.scroll(controller, to: offset)
            // 再試行してから、項目が届いて待機になる。
            controller.update(configuration: makeConfiguration(header: header, footer: true, state: .appending))
            await waitForFooter(top: header < 800 ? 750 : 1_060, in: controller, label)
            controller.update(configuration: makeConfiguration(count: 50, header: header, footer: true, state: .idle))
            await Support.waitForItems(50, in: controller)
            await Support.settleLayout(controller)
            XCTAssertNil(displayFrame(in: controller), "0 件の表示が残っています (\(label))")
            XCTAssertEqual(controller.collectionView.contentOffset.y, offset, accuracy: 0.5, "位置が動いています (\(label))")
            XCTAssertEqual(Support.itemFrame(offset: 0, in: controller)?.minY ?? -1, header, accuracy: 0.5, "項目の位置 (\(label))")
            let last = Support.itemFrame(offset: 49, in: controller)?.maxY ?? -1
            XCTAssertEqual(Support.rootFooterFrame(in: controller)?.minY ?? -2, last, accuracy: 0.5, "フッターの位置 (\(label))")
        }
    }

    func test項目が無くなると表示とフッターが末尾に収まった位置で見える() async {
        // ヘッダーの途中 (150) は新しい末尾 (310) を越えないため、そのまま保つ。
        for (header, offset, expected) in [(CGFloat(100), CGFloat(0), CGFloat(0)), (100, 700, 0), (1_000, 2_000, 310), (1_000, 150, 150)] {
            let label = "ヘッダー \(header) / 位置 \(offset)"
            let controller = makeController(count: 50, header: header, footer: true, state: .idle)
            let window = Support.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await Support.waitForItems(50, in: controller)
            Support.scroll(controller, to: offset)
            controller.update(configuration: makeConfiguration(header: header, footer: true, state: .endReached))
            // 動きの途中で行き過ぎたり戻ったりしない。
            let positions = await recordPositions(until: expected) {
                controller.collectionView.layer.presentation()?.bounds.minY
            }
            if offset - expected > 100 {
                XCTAssertTrue(positions.contains { $0 > expected + 1 && $0 < offset - 1 }, "動きの途中を観測できていません (\(label)): \(positions)")
            }
            XCTAssertTrue(positions.allSatisfy { $0 >= expected - 1 && $0 <= offset + 1 }, "行き過ぎています (\(label)): \(positions)")
            XCTAssertTrue(zip(positions, positions.dropFirst()).allSatisfy { $0 >= $1 - 1 }, "戻っています (\(label)): \(positions)")
            await Support.waitForItems(0, in: controller)
            await Support.settleLayout(controller)
            let isTall = header > 800
            await waitForDisplay(top: isTall ? 1_000 : 395, in: controller, label)
            await waitForFooter(top: isTall ? 1_060 : 750, in: controller, label)
            XCTAssertEqual(controller.collectionView.contentOffset.y, expected, accuracy: 0.5, label)
        }
    }

    // 直前が終端で末尾を表示していれば、末尾への挿入と同じく末尾へ送る (core/ADR-0021)。
    func test終端の空の末尾で項目が届くと末尾を表示する() async {
        let controller = makeController(header: 1_000, footer: true, state: .endReached)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForFooter(top: 1_060, in: controller, "はじめ")
        await Support.scrollToBottom(controller)
        controller.update(configuration: makeConfiguration(count: 3, header: 1_000, footer: true, state: .endReached))
        await Support.waitForItems(3, in: controller)
        await Support.waitUntil("末尾", value: { controller.collectionView.contentOffset.y }) { abs($0 - 490) < 0.5 }
    }

    // 項目が届いたとき、下端にあったフッターが、いったんヘッダーの近くへ飛ばずに新しい場所へ動く。
    func test項目が届いたときフッターは今の場所から新しい場所へ動く() async {
        let controller = makeController(header: 100, footer: true, state: .appending)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForFooter(top: 750, in: controller, "はじめ")
        guard let footerView = Support.rootFooterView(in: controller) else {
            XCTFail("フッターがありません")
            return
        }
        // 3 行 (240pt) のとき、フッターは 750 から 340 へ動く。
        controller.update(configuration: makeConfiguration(count: 3, header: 100, footer: true, state: .endReached))
        var positions: [CGFloat] = []
        for _ in 0..<40 {
            try? await Task.sleep(for: .milliseconds(10))
            if let presentation = footerView.layer.presentation() {
                positions.append(presentation.frame.minY)
            }
        }
        await waitForFooter(top: 340, in: controller, "届いた後")
        XCTAssertGreaterThan(positions.first ?? 0, 500, "動き始めで飛んでいます: \(positions.prefix(5))")
        XCTAssertGreaterThanOrEqual(positions.min() ?? 0, 339, "新しい場所を行き過ぎています")
    }

    // MARK: - 操作

    func test高いヘッダーの操作と再試行がどちらも押せる() async {
        // 中の操作には UIKit のボタンを使う。SwiftUI のボタンは、試験から押した扱いにできないため。
        let probe = KsPagingProbe()
        var headerTaps = 0
        let view = KsCollectionView([KsPagingRow](), layout: .list) { _ in KsPagingFixedView(text: "", height: 1) }
            .paging(.failed, onLoadMore: probe.loadMoreAction)
            .pagingFailedPlaceholder { retry in KsEmptyDisplayButton(action: retry).frame(width: 390, height: 60) }
            .header { KsEmptyDisplayButton { headerTaps += 1 }.frame(width: 390, height: 700) }
            .footer { KsPagingLabeledView(label: "フッター", height: Self.footerHeight) }
        let controller = KsCollectionViewController(configuration: view.configuration)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForDisplay(top: 700, in: controller, "はじめ")
        guard let header = headerView(in: controller), let placeholder = controller.pagingPlaceholderView else {
            XCTFail("ヘッダーか 0 件の表示がありません")
            return
        }
        // 見えている範囲の真ん中 (ヘッダーの中) はヘッダーに、ヘッダーの下は 0 件の表示に当たる。
        let center = window.hitTest(CGPoint(x: 195, y: 400), with: nil)
        XCTAssertTrue(center.map { $0.isDescendant(of: header) } ?? false, "ヘッダーに当たりません: \(String(describing: center))")
        let display = window.hitTest(CGPoint(x: 195, y: 730), with: nil)
        XCTAssertTrue(display.map { $0.isDescendant(of: placeholder) } ?? false, "0 件の表示に当たりません: \(String(describing: display))")
        (center as? UIButton)?.sendActions(for: .touchUpInside)
        XCTAssertEqual(headerTaps, 1, "ヘッダーの操作が行われません")
        XCTAssertEqual(probe.loadMoreCount, 0)
        (display as? UIButton)?.sendActions(for: .touchUpInside)
        await Support.waitUntil("再試行の次ページ要求", value: { probe.loadMoreCount }) { $0 == 1 }
        XCTAssertEqual(headerTaps, 1)
        // 0 件の表示の上から始めたドラッグも、一覧のスクロールになる。
        XCTAssertTrue(placeholder.isDescendant(of: controller.collectionView))
    }

    func test引っ張って取り直す間も表示はヘッダーの下にあり終わると元の場所に戻る() async {
        let probe = KsPagingProbe()
        let gate = KsPagingGate()
        probe.refreshGate = gate
        var configuration = makeConfiguration(header: 100, footer: true, state: .endReached)
        configuration.refresh = probe.refreshAction
        let controller = KsCollectionViewController(configuration: configuration)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForDisplay(top: 395, in: controller, "はじめ")

        // 標準の部品は、試験から値の変化を送っても登録先へ届けないため、登録された処理を直接呼ぶ。
        let control = controller.pullRefreshControl
        control.beginRefreshing()
        for target in control.allTargets {
            for action in control.actions(forTarget: target, forControlEvent: .valueChanged) ?? [] {
                _ = (target as NSObject).perform(Selector(action), with: control)
            }
        }
        await Support.waitUntil("取り直しの開始", value: { probe.refreshCount }) { $0 == 1 }
        await waitForDisplay(top: 395, in: controller, "取り直しの間")
        gate.open()
        await Support.waitUntil("取り直しの終わり", value: { controller.isPullRefreshing }) { !$0 }
        await Support.waitUntil("先頭に戻る", value: { controller.collectionView.contentOffset.y }) { abs($0) < 0.5 }
        await waitForDisplay(top: 395, in: controller, "取り直しの後")
    }

    func test先頭へのスクロールの命令はヘッダーの上端を表示し末尾への命令では動かない() async {
        let scrollController = KsScrollController()
        var configuration = makeConfiguration(header: 1_000, footer: true, state: .failed)
        configuration.scrollController = scrollController
        let controller = KsCollectionViewController(configuration: configuration)
        let window = Support.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await waitForDisplay(top: 1_000, in: controller, "はじめ")
        Support.scroll(controller, to: 200)
        for (command, expected) in [({ scrollController.scrollToEnd(animated: false) }, CGFloat(200)), ({ scrollController.scrollToStart(animated: false) }, 0)] {
            let processed = controller.processedCommandCount
            command()
            await Support.waitUntil("命令の処理", value: { controller.processedCommandCount }) { $0 == processed + 1 }
            XCTAssertEqual(controller.collectionView.contentOffset.y, expected, accuracy: 0.5)
        }
    }

    // MARK: - 部品

    private func makeConfiguration(
        count: Int = 0,
        header: CGFloat? = nil,
        footer: Bool = false,
        state: KsPagingState,
        displayHeight: CGFloat = KsEmptyDisplayTests.displayHeight,
        top: CGFloat = 0,
        bottom: CGFloat = 0,
        headerContent: (() -> any View)? = nil,
        footerContent: (() -> any View)? = nil,
        displayContent: (() -> any View)? = nil
    ) -> KsCollectionConfiguration<KsPagingRow> {
        let display = { (label: String) in
            displayContent.map { AnyView($0()) } ?? AnyView(KsPagingLabeledView(label: label, height: displayHeight))
        }
        var view = KsCollectionView(
            (0..<count).map { KsPagingRow(id: $0) },
            layout: .list,
            contentPadding: EdgeInsets(top: top, leading: 0, bottom: bottom, trailing: 0)
        ) { row in
            KsPagingFixedView(text: "\(row.id)", height: Self.rowHeight)
        }
        .paging(state) {}
        .pagingLoadingPlaceholder { display("最初の読み込み中") }
        .pagingFailedPlaceholder { _ in display("失敗 (0 件)") }
        .pagingEmptyPlaceholder { display("空") }
        if let headerContent {
            view = view.header { AnyView(headerContent()) }
        } else if let header {
            view = view.header { KsPagingLabeledView(label: "ヘッダー", height: header) }
        }
        if let footerContent {
            view = view.footer { AnyView(footerContent()) }
        } else if footer {
            view = view.footer { KsPagingLabeledView(label: "フッター", height: Self.footerHeight) }
        }
        var configuration = view.configuration
        configuration.showsSeparators = false
        return configuration
    }

    private func makeController(
        count: Int = 0,
        header: CGFloat? = nil,
        footer: Bool = false,
        state: KsPagingState
    ) -> KsCollectionViewController<KsPagingRow> {
        KsCollectionViewController(configuration: makeConfiguration(count: count, header: header, footer: footer, state: state))
    }

    private func headerView(in controller: KsCollectionViewController<KsPagingRow>) -> KsHostingSupplementaryView? {
        controller.collectionView.visibleSupplementaryViews(ofKind: KsSupplementaryKind.rootHeader)
            .compactMap { $0 as? KsHostingSupplementaryView }
            .first
    }

    // 0 件の表示の、内容の座標での位置。出ていなければ nil。
    private func displayFrame(in controller: KsCollectionViewController<KsPagingRow>) -> CGRect? {
        guard
            let placeholder = controller.pagingPlaceholderView,
            !placeholder.isHidden,
            let content = placeholder.hostedContentView
        else {
            return nil
        }
        placeholder.layoutIfNeeded()
        return content.convert(content.bounds, to: controller.collectionView)
    }

    // 描画中の位置を、期待する位置に着いて落ち着くまで (期限 5 秒) 記録する。着かないか、途中で位置を取れなくなれば失敗させる。
    // 初めから期待する位置にある場合も、差分の適用と位置合わせの動き (約 0.3 秒) が終わるまでは見続ける。
    private func recordPositions(
        until expected: CGFloat,
        line: UInt = #line,
        _ position: () -> CGFloat?
    ) async -> [CGFloat] {
        var positions: [CGFloat] = []
        let start = ContinuousClock.now
        while ContinuousClock.now < start + .seconds(5) {
            guard let value = position() else {
                // 更新が画面に反映されるまでは、描画中の位置が無い。
                if positions.isEmpty {
                    try? await Task.sleep(for: .milliseconds(10))
                    continue
                }
                XCTFail("位置を取れません: \(positions)", line: line)
                return positions
            }
            positions.append(value)
            let settled = positions.suffix(10)
            if ContinuousClock.now >= start + .milliseconds(400), settled.count == 10, settled.allSatisfy({ abs($0 - expected) < 0.5 }) { return positions }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("期待する位置 \(expected) に着きません: \(positions.suffix(10))", line: line)
        return positions
    }

    private func waitForDisplay(
        top: CGFloat,
        height: CGFloat = KsEmptyDisplayTests.displayHeight,
        in controller: KsCollectionViewController<KsPagingRow>,
        _ label: String,
        line: UInt = #line
    ) async {
        await Support.waitUntil("0 件の表示の位置 \(top)+\(height) (\(label))", value: { () -> CGRect? in
            controller.collectionView.layoutIfNeeded()
            return displayFrame(in: controller)
        }, line: line) {
            guard let frame = $0 else { return false }
            return abs(frame.minY - top) < 0.5 && abs(frame.height - height) < 0.5
        }
    }

    private func waitForFooter(
        top: CGFloat,
        in controller: KsCollectionViewController<KsPagingRow>,
        _ label: String,
        line: UInt = #line
    ) async {
        await Support.waitUntil("フッターの枠の上端 \(top) (\(label))", value: { () -> CGFloat? in
            controller.collectionView.layoutIfNeeded()
            return Support.rootFooterFrame(in: controller)?.minY
        }, line: line) {
            $0.map { abs($0 - top) < 0.5 } ?? false
        }
    }
}

@MainActor
private final class KsEmptyDisplayHeightModel: ObservableObject {
    @Published var height: CGFloat = 0
}

private struct KsEmptyDisplayButton: UIViewRepresentable {
    let action: @MainActor () -> Void

    func makeUIView(context: Context) -> UIButton {
        UIButton(primaryAction: UIAction { _ in action() })
    }

    func updateUIView(_ uiView: UIButton, context: Context) {}
}

// 高さをモデルで決める中身。
private struct KsEmptyDisplayObservedView: View {
    @ObservedObject var model: KsEmptyDisplayHeightModel
    let label: String

    var body: some View {
        KsPagingLabeledView(label: label, height: model.height)
    }
}
#endif
