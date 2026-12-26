#if canImport(UIKit)
import SwiftUI
import UIKit
import XCTest
@_spi(KsMeasurement) @testable import KsCollectionView

/// スクロールの命令の着地の位置と、動いている間の向き・更新・取りやめを、実際のレイアウトの上で確かめる。
@MainActor
final class KsScrollCommandTests: XCTestCase {
    private typealias Support = KsPagingTestSupport
    private static let size = CGSize(width: 390, height: 700)
    // 一覧のどの余白の組み合わせでも内側に収まらない高さの項目。
    private static let tallID = 200
    private nonisolated static let rowSpacing: Double = 7

    private struct Row: Identifiable, Equatable {
        let id: Int
        var height: CGFloat
        var group: Int
    }

    private struct Settings {
        var top: CGFloat = 30
        var bottom: CGFloat = 50
        var layout: KsCollectionLayout = .list(rowSpacing: KsScrollCommandTests.rowSpacing, groupSpacing: 11, headerItemSpacing: 5)
        var headerHeight: CGFloat?
        var footerHeight: CGFloat?
        var pinsGroups = false
        var paging: KsPagingState?
        var refresh: (@MainActor () async -> Void)?
    }

    private enum Target {
        case item(Int, KsScrollPosition)
        case start
        case end
    }

    // MARK: - 着地の位置

    func test項目への命令は余白の内側に合わせて着地する() async {
        for (label, settings) in [
            ("余白なし", Settings(top: 0, bottom: 0)),
            ("小さい余白・ヘッダーとフッターあり", Settings(top: 30, bottom: 50, headerHeight: 260, footerHeight: 130)),
            ("大きい余白", Settings(top: 120, bottom: 90)),
            ("グリッド", Settings(top: 30, bottom: 50, layout: .grid(columns: .fixed(2), rowSpacing: Self.rowSpacing))),
        ] {
            await verifyLandings(settings, label: label)
        }
    }

    func test固定の見出しのある一覧では見出しと上の余白のうちより下まで届く方の下に置く() async {
        for (top, safeTop) in [(CGFloat(0), CGFloat(0)), (170, 0), (30, 47), (170, 47)] {
            let settings = Settings(top: top, bottom: 50, headerHeight: 90, pinsGroups: true)
            await verifyLandings(settings, safeTop: safeTop, label: "上の余白 \(top)・安全領域 \(safeTop)")
        }
    }

    func testアニメーションつきの命令は一方向に動いて余白の内側に着地する() async {
        let targets: [Target] = [.item(20, .start), .item(60, .center), .item(40, .end), .item(Self.tallID, .center), .start, .end]
        for settings in [
            Settings(top: 30, bottom: 50, headerHeight: 260),
            Settings(top: 120, bottom: 90, headerHeight: 90, pinsGroups: true),
            Settings(top: 0, bottom: 0, pinsGroups: true),
        ] {
            // 余白の無い一覧の標準の動きは、ホストアプリの無いテストでは動き出さないため確かめる対象から外す。
            let ownMotionTargets = settings.top > 0 ? targets : [.item(20, .start), .item(290, .start), .start]
            await verifyLandings(settings, targets: ownMotionTargets, animated: true, label: "\(settings)")
        }
    }

    func test余白の無い一覧で一部が見えている高い項目は中央や末尾の指定でも先頭に合わせる() async {
        let (controller, scroll, window) = await show(Settings(top: 0, bottom: 0))
        defer { window.isHidden = true }
        for position in [KsScrollPosition.center, .end] {
            // 高い項目の先頭が一覧の下の方に見えている位置から送る。
            await run(.item(Self.tallID - 3, .start), animated: false, scroll, controller)
            await run(.item(Self.tallID, position), animated: true, scroll, controller)
            assertLanded(.item(Self.tallID, position), Settings(top: 0, bottom: 0), controller, "\(position)")
        }
    }

    func test末尾への命令は高い最後の項目でも下端を内側の末尾に合わせる() async {
        for footer in [nil, CGFloat(400)] {
            let settings = Settings(top: 30, bottom: 50, footerHeight: footer)
            var rows = Self.makeRows(120)
            rows[119].height = 1_000
            let (controller, scroll, window) = await show(settings, rows: rows)
            defer { window.isHidden = true }
            for animated in [false, true] {
                await run(.start, animated: false, scroll, controller)
                await run(.end, animated: animated, scroll, controller)
                assertLanded(.end, settings, controller, "フッター \(String(describing: footer))・動き \(animated)")
            }
        }
    }

    func test画面の外で高くなったヘッダーのある一覧で先頭へ送るとヘッダーの全体が見える() async {
        for (top, animated) in [(CGFloat(30), false), (0, true)] {
            var settings = Settings(top: top, bottom: top, headerHeight: 80)
            let (controller, scroll, window) = await show(settings)
            defer { window.isHidden = true }
            await run(.item(150, .start), animated: false, scroll, controller)
            settings.headerHeight = 420
            controller.update(configuration: makeConfiguration(settings, Self.makeRows(300), scroll))
            await Support.settleLayout(controller)
            await run(.start, animated: animated, scroll, controller)

            let label = "余白 \(top)・動き \(animated)"
            XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5, label)
            let first = Support.itemFrame(offset: 0, in: controller)?.minY ?? 0
            XCTAssertEqual(first, top + 420, accuracy: 0.6, "ヘッダーの全体が見えていません (\(label))")
        }
    }

    func test中身が一覧より短ければ命令で動かない() async {
        let (controller, scroll, window) = await show(Settings(), rows: Self.makeRows(4))
        defer { window.isHidden = true }
        for target in [Target.item(2, .start), .end] {
            for animated in [false, true] {
                await run(target, animated: animated, scroll, controller)
                XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5, "\(target)")
            }
        }
    }

    // MARK: - 動いている間の更新

    func test動いている間に更新が届いても行き先の項目は新しい値での位置に着く() async {
        struct Change {
            let label: String
            var settings = Settings()
            var rows: ([Row]) -> [Row] = { $0 }
            var size: CGSize?
        }
        let grid = KsCollectionLayout.grid(columns: .fixed(2), rowSpacing: 3)
        let changes = [
            Change(label: "前への追加", rows: { Self.makeRows(20, from: 1_000) + $0 }),
            Change(label: "前の削除と行き先の並べ替え", rows: { rows in
                var rows = Array(rows.dropFirst(30))
                rows.insert(rows.remove(at: 120), at: 190)
                return rows
            }),
            Change(label: "行の高さ", rows: { $0.map { Row(id: $0.id, height: $0.height + 35, group: $0.group) } }),
            Change(label: "余白", settings: Settings(top: 140, bottom: 10)),
            Change(label: "layout 値", settings: Settings(layout: grid)),
            Change(label: "一覧の大きさ", size: CGSize(width: 330, height: 480)),
        ]
        for change in changes {
            let rows = Self.makeRows(300)
            let (controller, scroll, window) = await show(Settings(), rows: rows)
            defer { window.isHidden = true }
            scroll.scrollTo(id: 150, position: .center)
            await waitUntilMoving(controller)
            let intermediate = controller.collectionView.contentOffset.y

            if let size = change.size {
                resize(window, controller, to: size)
                XCTAssertFalse(controller.hasPendingAnchor, "動いている間に位置を控えると、行き先から引き戻します")
            } else {
                controller.update(configuration: makeConfiguration(change.settings, change.rows(rows), scroll))
            }
            await waitUntilLanded(controller)
            assertLanded(.item(150, .center), change.settings, controller, "\(change.label): 着いた直後")
            await Support.settleLayout(controller)
            assertLanded(.item(150, .center), change.settings, controller, "\(change.label): 落ち着いた後")
            XCTAssertGreaterThan(controller.collectionView.contentOffset.y, intermediate, change.label)
        }
    }

    func test動いている間に届いた更新で行が離れた位置から滑り込まない() async {
        let changes: [(String, ([Row]) -> [Row])] = [
            ("前への追加", { Self.makeRows(20, from: 1_000) + $0 }),
            ("末尾への追加", { $0 + Self.makeRows(20, from: 1_000) }),
            ("行の高さ", { $0.map { Row(id: $0.id, height: $0.height + 35, group: $0.group) } }),
        ]
        for (label, change) in changes {
            // 動き始めと、動きの速い頃に届ける。行き先は推定の高さで求めるため、実際に着く位置より遠いことがある。
            for progress in [CGFloat(0.1), 0.5] {
                let rows = Self.makeRows(300)
                let (controller, scroll, window) = await show(Settings(), rows: rows)
                defer { window.isHidden = true }
                let distance = expectedOffset(.item(150, .center), Settings(), controller)
                scroll.scrollTo(id: 150, position: .center)
                await Support.waitUntil("途中の位置", value: { controller.collectionView.contentOffset.y }) {
                    $0 > distance * progress
                }
                XCTAssertTrue(controller.isCommandScrolling, "更新の前に着いています (\(label)・\(progress))")

                let recorder = KsScrollMotionRecorder(controller.collectionView)
                controller.update(configuration: makeConfiguration(Settings(), change(rows), scroll))
                await waitUntilLanded(controller)
                await Support.waitUntil("差分の適用の終わり", value: { controller.isApplyingSnapshot }) { !$0 }
                let frames = recorder.frameCount
                await Support.waitUntil("着いた後のフレーム", value: { recorder.frameCount }) { $0 >= frames + 3 }
                recorder.stop()
                XCTAssertLessThan(recorder.largestDisplacement, 1, "行が離れた位置から動いています (\(label)・\(progress))")
                assertLanded(.item(150, .center), Settings(), controller, "\(label)・\(progress)")
            }
        }
    }

    func test命令の途中の差し替えで見えている行は飛ばず戻らない() async {
        struct Case {
            let label: String
            let from: Int
            let to: Int
            // 届けるときの、行き先までの残り。増減する高さより短いときも確かめる。
            let remaining: CGFloat
            // 見えている行の識別子を受け取り、差し替え後の配列を返す。
            let change: ([Row], [Int]) -> [Row]
        }
        func moving(_ ids: [Int], to index: Int) -> ([Row]) -> [Row] {
            { rows in
                var rest = rows.filter { !ids.contains($0.id) }
                rest.insert(contentsOf: rows.filter { ids.contains($0.id) }, at: index)
                return rest
            }
        }
        let inserting = { (rows: [Row], _: [Int]) in Self.makeRows(3, from: 1_000) + rows }
        let cases = [
            Case(label: "下へ・前への追加", from: 4, to: 14, remaining: 400, change: inserting),
            Case(label: "上へ・前への追加", from: 50, to: 40, remaining: 100, change: inserting),
            Case(label: "下へ・前の削除", from: 40, to: 50, remaining: 100, change: { rows, _ in Array(rows.dropFirst(3)) }),
            Case(label: "下へ・前の行の高さ", from: 4, to: 14, remaining: 400, change: { rows, _ in
                rows.map { $0.id < 2 ? Row(id: $0.id, height: $0.height + 90, group: $0.group) : $0 }
            }),
            Case(label: "下へ・先頭の行を行き先の先へ", from: 50, to: 80, remaining: 1_000, change: { rows, visible in
                moving(Array(visible.prefix(1)), to: 200)(rows)
            }),
            Case(label: "上へ・先頭の行を下の遠くへ", from: 80, to: 50, remaining: 1_000, change: { rows, visible in
                moving(Array(visible.prefix(1)), to: 200)(rows)
            }),
            // 見えている行のほとんどが一緒に移ったら、その行を見せたまま進む。
            Case(label: "下へ・先頭のほかの行を上へ", from: 50, to: 80, remaining: 1_000, change: { rows, visible in
                moving(Array(visible.dropFirst()), to: 20)(rows)
            }),
        ]
        for testCase in cases {
            let label = testCase.label
            let rows = Self.makeRows(260).map { $0.id == Self.tallID ? Row(id: $0.id, height: 60, group: $0.group) : $0 }
            let (controller, scroll, window) = await show(Settings(), rows: rows)
            defer { window.isHidden = true }
            await run(.item(testCase.from, .start), animated: false, scroll, controller)
            scroll.scrollTo(id: testCase.to, position: .center)
            await waitUntilMoving(controller)
            await Support.waitUntil("行き先までの残り (\(label))", value: { () -> CGFloat in
                let target = self.expectedOffset(.item(testCase.to, .center), Settings(), controller)
                return abs(target - controller.collectionView.contentOffset.y)
            }) { $0 < testCase.remaining }
            XCTAssertTrue(controller.isCommandScrolling, "更新の前に着いています (\(label))")

            controller.collectionView.layoutIfNeeded()
            let visible = controller.collectionView.indexPathsForVisibleItems.sorted()
                .compactMap { controller.dataSource.itemIdentifier(for: $0)?.value.base as? Int }
            let observed = visible[visible.count / 2]
            func screenPosition() -> CGFloat {
                frame(of: AnyHashable(observed), controller).minY - controller.collectionView.contentOffset.y
            }
            let before = screenPosition()
            let recorder = KsScrollMotionRecorder(controller.collectionView, direction: testCase.to > testCase.from ? 1 : -1)
            controller.update(configuration: makeConfiguration(Settings(), testCase.change(rows, visible), scroll))
            recorder.record()
            XCTAssertEqual(screenPosition(), before, accuracy: 1, "行が飛んでいます (\(label))")
            await waitUntilLanded(controller)
            recorder.stop()
            XCTAssertLessThan(recorder.largestReverseMovement, 1, "逆向きに動いています (\(label))")
            await Support.settleLayout(controller)
            assertLanded(.item(testCase.to, .center), Settings(), controller, label)
        }
    }

    func test命令の途中の更新で新しく見える行の高さが実測に変わっても見えている行は飛ばず戻らない() async {
        struct Case {
            let label: String
            var from = 62
            var to = 72
            var remaining: CGFloat = 120
            var settings = Settings()
            var next = Settings()
            // 続けて届ける差し替え。間にレイアウトを挟まない。
            var changes: [([Row]) -> [Row]] = [{ $0 }]
            // 見えている行の高さや間隔そのものが変わる更新では、その分だけ動く。
            var tolerance: CGFloat = 1
        }
        let added = { (count: Int, group: Int) in
            (0..<count).map { Row(id: 1_000 + $0, height: 40 + CGFloat($0 * 37 % 90), group: group) }
        }
        let taller = { (rows: [Row]) in rows.map { Row(id: $0.id, height: $0.height + 35, group: $0.group) } }
        let pinned = Settings(pinsGroups: true)
        let cases = [
            Case(label: "前への追加・遠い", remaining: 600, changes: [{ added(20, 0) + $0 }]),
            Case(label: "前への追加・近い", changes: [{ added(20, 0) + $0 }]),
            Case(label: "前の削除", remaining: 600, changes: [{ Array($0.dropFirst(20)) }]),
            Case(label: "続けて 2 回の追加", changes: [{ added(20, 0) + $0 }, { added(40, 0) + $0 }]),
            Case(label: "追加の直後の削除", changes: [{ added(20, 0) + $0 }, { added(10, 0) + $0 }]),
            Case(label: "固定の見出しのあるグループの追加", from: 152, to: 143, settings: pinned, next: pinned, changes: [{ added(20, 99) + $0 }]),
            Case(label: "余白・下へ", next: Settings(top: 140, bottom: 10)),
            Case(label: "余白・上へ", from: 152, to: 143, next: Settings(top: 140, bottom: 10)),
            Case(label: "行間", next: Settings(layout: .list(rowSpacing: 20)), tolerance: 100),
            Case(label: "前への追加と行の高さ", from: 152, to: 143, changes: [{ added(20, 0) + taller($0) }], tolerance: 100),
        ]
        for testCase in cases {
            let (label, target) = (testCase.label, Target.item(testCase.to, .start))
            let rows = Self.makeRows(190)
            let (controller, scroll, window) = await show(testCase.settings, rows: rows)
            defer { window.isHidden = true }
            await run(.item(testCase.from, .start), animated: false, scroll, controller)
            scroll.scrollTo(id: testCase.to)
            await waitUntilMoving(controller)
            await Support.waitUntil("行き先までの残り (\(label))", value: { () -> CGFloat in
                abs(self.expectedOffset(target, testCase.settings, controller) - controller.collectionView.contentOffset.y)
            }) { $0 < testCase.remaining }
            XCTAssertTrue(controller.isCommandScrolling, "更新の前に着いています (\(label))")

            let recorder = KsScrollMotionRecorder(controller.collectionView, direction: testCase.to > testCase.from ? 1 : -1)
            let visible = controller.collectionView.indexPathsForVisibleItems.sorted()
                .compactMap { controller.dataSource.itemIdentifier(for: $0)?.value }
            let observed = visible[visible.count / 2]
            func screenPosition() -> CGFloat {
                frame(of: observed, controller).minY - controller.collectionView.contentOffset.y
            }
            let before = screenPosition()
            for change in testCase.changes {
                controller.update(configuration: makeConfiguration(testCase.next, change(rows), scroll))
            }
            recorder.record()
            XCTAssertEqual(screenPosition(), before, accuracy: testCase.tolerance, "行が飛んでいます (\(label))")
            await waitUntilLanded(controller)
            recorder.record()
            recorder.stop()
            XCTAssertLessThan(recorder.largestReverseMovement, testCase.tolerance, "逆向きに動いています (\(label))")
            await Support.settleLayout(controller)
            assertLanded(target, testCase.next, controller, label)
        }
    }

    func test見えている2行の片方が遠くへ移っても追わない() async {
        for index in [0, 1] {
            let rows = Self.makeRows(120, height: 600)
            let (controller, scroll, window) = await show(Settings(), rows: rows)
            defer { window.isHidden = true }
            await run(.item(80, .start), animated: false, scroll, controller)
            scroll.scrollTo(id: 40, position: .start)
            await waitUntilMoving(controller)
            await Support.waitUntil("2 行だけが見える位置", value: { controller.collectionView.indexPathsForVisibleItems.count }) {
                $0 == 2
            }
            let visible = controller.collectionView.indexPathsForVisibleItems.sorted()
                .compactMap { controller.dataSource.itemIdentifier(for: $0)?.value.base as? Int }
            var next = rows
            next.insert(next.remove(at: visible[index]), at: 110)
            let before = controller.collectionView.contentOffset.y
            controller.update(configuration: makeConfiguration(Settings(), next, scroll))
            XCTAssertTrue(controller.isCommandScrolling)
            // 残った行は、上の行が抜けた 1 行分だけ動く。
            XCTAssertEqual(controller.collectionView.contentOffset.y, before, accuracy: 608, "移った行を追っています (\(index))")
            await waitUntilLanded(controller)
            await Support.settleLayout(controller)
            assertLanded(.item(40, .start), Settings(), controller, "\(index)")
        }
    }

    func test動いている間に安全領域が変わっても固定の見出しのすぐ下に着く() async {
        let settings = Settings(pinsGroups: true)
        let (controller, scroll, window) = await show(settings)
        defer { window.isHidden = true }
        scroll.scrollTo(id: 150)
        await waitUntilMoving(controller)
        controller.additionalSafeAreaInsets.top = 60
        await waitUntilLanded(controller)
        await Support.settleLayout(controller)
        XCTAssertGreaterThanOrEqual(controller.collectionView.safeAreaInsets.top, 60)
        assertLanded(.item(150, .start), settings, controller, "安全領域")
    }

    func test行き先の項目が消えたらその場で止まる() async {
        // 配置も同時に変わる更新でも、先頭や末尾へは飛ばない。
        for top in [CGFloat(30), 90] {
            let rows = Self.makeRows(300)
            let (controller, scroll, window) = await show(Settings(), rows: rows)
            defer { window.isHidden = true }
            scroll.scrollTo(id: 250)
            await waitUntilMoving(controller)
            let stopped = controller.collectionView.contentOffset.y
            controller.update(
                configuration: makeConfiguration(Settings(top: top), rows.filter { $0.id != 250 }, scroll)
            )
            XCTAssertFalse(controller.isCommandScrolling)
            await Support.settleLayout(controller)
            XCTAssertEqual(controller.collectionView.contentOffset.y, stopped, accuracy: 150, "上の余白 \(top)")
        }
    }

    func test端に留める差し替えは動いている末尾への命令より優先される() async {
        for paging in [KsPagingState?.none, .endReached] {
            let settings = Settings(paging: paging)
            // 行の高さを揃える。不揃いだと、入った行の高さの推定と実測の差の分、命令が無くても末尾の手前で止まる。
            let rows = Self.makeRows(60, height: 80)
            let (controller, scroll, window) = await show(settings, rows: rows)
            defer { window.isHidden = true }
            await run(.end, animated: false, scroll, controller)
            scroll.scrollToEnd()
            await Support.waitUntil("命令の開始", value: { controller.isCommandScrolling }) { $0 }

            controller.update(configuration: makeConfiguration(settings, rows + Self.makeRows(5, from: 500, height: 80), scroll))
            XCTAssertFalse(controller.isCommandScrolling)
            await Support.settleLayout(controller)
            let bottom = Support.bottomOffset(in: controller)
            XCTAssertEqual(controller.collectionView.contentOffset.y, bottom, accuracy: 1, "\(String(describing: paging))")
        }
    }

    func test塊の件数が変わる更新でも端に留める差し替えは動いている命令より優先される() async {
        let layout = { (count: Int) in KsCollectionLayout.grid(columns: .fixed(count), rowSpacing: Self.rowSpacing) }
        let rows = Self.makeRows(1_300, height: 80)
        let added = Self.makeRows(6, from: 5_000, height: 80)
        for (columns, newColumns, atEnd) in [(2, 3, true), (3, 2, true), (2, 3, false), (3, 2, false)] {
            let label = "\(columns) 列から \(newColumns) 列・\(atEnd ? "末尾" : "先頭")"
            let (controller, scroll, window) = await show(Settings(layout: layout(columns)), rows: rows)
            defer { window.isHidden = true }
            await run(atEnd ? .end : .start, animated: false, scroll, controller)
            if atEnd { scroll.scrollToEnd() } else { scroll.scrollToStart() }
            await Support.waitUntil("命令の開始", value: { controller.isCommandScrolling }) { $0 }

            let next = atEnd ? rows + added : added + rows
            controller.update(configuration: makeConfiguration(Settings(layout: layout(newColumns)), next, scroll))
            XCTAssertFalse(controller.isCommandScrolling, label)
            await Support.settleLayout(controller)
            let edge = atEnd ? Support.bottomOffset(in: controller) : 0
            XCTAssertEqual(controller.collectionView.contentOffset.y, edge, accuracy: 1, label)
        }
    }

    func test端に留める差し替えの直後に別の更新が続いても端に留まる() async {
        let layout = { (count: Int) in KsCollectionLayout.grid(columns: .fixed(count), rowSpacing: Self.rowSpacing) }
        let rows = Self.makeRows(1_300, height: 80)
        let (controller, scroll, window) = await show(Settings(layout: layout(3)), rows: rows)
        defer { window.isHidden = true }
        await run(.end, animated: false, scroll, controller)
        scroll.scrollToEnd()
        await Support.waitUntil("命令の開始", value: { controller.isCommandScrolling }) { $0 }
        var next = rows + Self.makeRows(6, from: 5_000, height: 80)
        controller.update(configuration: makeConfiguration(Settings(layout: layout(2)), next, scroll))
        XCTAssertTrue(controller.isApplyingSnapshot, "1 つめの差分の適用が終わっていて、重なりを確かめられません")
        // 行間も変えて、見ていた位置を控えさせる。
        next[1_290].group += 1
        let last = Settings(layout: .grid(columns: .fixed(2), rowSpacing: Self.rowSpacing + 3))
        controller.update(configuration: makeConfiguration(last, next, scroll))
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, Support.bottomOffset(in: controller), accuracy: 1)
        // 控えた位置が残っていると、中身の同じ描き直しで戻る。
        controller.update(configuration: makeConfiguration(last, next, scroll))
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, Support.bottomOffset(in: controller), accuracy: 1, "描き直し")
    }

    func test端に留める差し替えは動いている先頭への命令より優先される() async {
        let rows = Self.makeRows(60)
        let (controller, scroll, window) = await show(Settings(), rows: rows)
        defer { window.isHidden = true }
        scroll.scrollToStart()
        await Support.waitUntil("命令の開始", value: { controller.isCommandScrolling }) { $0 }
        controller.update(configuration: makeConfiguration(Settings(), Self.makeRows(5, from: 500) + rows, scroll))
        XCTAssertFalse(controller.isCommandScrolling)
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5)
    }

    func test次のページの追加では命令の時点で最後だった項目に着く() async {
        let settings = Settings(paging: .appending)
        let rows = Self.makeRows(100)
        let (controller, scroll, window) = await show(settings, rows: rows)
        defer { window.isHidden = true }
        scroll.scrollToEnd()
        await waitUntilMoving(controller)
        controller.update(
            configuration: makeConfiguration(Settings(paging: .idle), rows + Self.makeRows(40, from: 500), scroll)
        )
        await waitUntilLanded(controller)
        await Support.settleLayout(controller)
        assertLanded(.item(99, .end), settings, controller, "次のページの追加")
    }

    func test取り直しの結果は動いている命令より優先して先頭を表示する() async {
        let rows = Self.makeRows(300)
        for (label, results) in [("違う配列", Self.makeRows(80, from: 1_000)), ("同じ配列", rows)] {
            let (controller, scroll, window) = await show(Settings(paging: .refreshing), rows: rows)
            defer { window.isHidden = true }
            scroll.scrollTo(id: 150)
            await waitUntilMoving(controller)
            controller.update(configuration: makeConfiguration(Settings(paging: .idle), results, scroll))
            XCTAssertFalse(controller.isCommandScrolling, label)
            await Support.settleLayout(controller)
            XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5, label)
        }
    }

    func testPullToRefreshの結果は動いている命令より優先して先頭を表示する() async {
        let rows = Self.makeRows(300)
        for (label, results) in [("違う配列", Self.makeRows(80, from: 1_000)), ("同じ配列", rows)] {
            let gate = KsPagingGate()
            let settings = Settings(refresh: { await gate.wait() })
            let (controller, scroll, window) = await show(settings, rows: rows)
            defer { window.isHidden = true }
            let control = controller.pullRefreshControl
            control.beginRefreshing()
            // ホストアプリの無いテストでは `sendActions(for:)` が届かないため、登録された処理を直接呼ぶ。
            for target in control.allTargets {
                for action in control.actions(forTarget: target, forControlEvent: .valueChanged) ?? [] {
                    _ = (target as NSObject).perform(Selector(action), with: control)
                }
            }
            await Support.waitUntil("取り直しの処理の待ち", value: { gate.waitingCount }) { $0 == 1 }
            scroll.scrollTo(id: 150)
            await waitUntilMoving(controller)

            controller.update(configuration: makeConfiguration(settings, results, scroll))
            gate.open()
            await Support.waitUntil("取り直しの終わり", value: { controller.isPullRefreshing }) { !$0 }
            XCTAssertFalse(controller.isCommandScrolling, label)
            await Support.settleLayout(controller)
            let collectionView = controller.collectionView!
            XCTAssertEqual(collectionView.contentOffset.y, -collectionView.adjustedContentInset.top, accuracy: 0.5, label)
        }
    }

    func test余白の変更と同時の取り直しの結果は前の位置へ戻らず先頭を表示する() async {
        let rows = Self.makeRows(300)
        let (controller, scroll, window) = await show(Settings(paging: .refreshing), rows: rows)
        defer { window.isHidden = true }
        await run(.item(150, .start), animated: false, scroll, controller)
        // 見ていた項目は、新しい配列にも残る。
        let results = Self.makeRows(5, from: 1_000) + rows
        controller.update(configuration: makeConfiguration(Settings(top: 90, paging: .idle), results, scroll))
        await Support.waitUntil("差分の適用の終わり", value: { controller.isApplyingSnapshot }) { !$0 }
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5)
    }

    // MARK: - 列数の変化

    func test列数の変更と同時の命令は変更の後の並びで着地する() async {
        // 塊の件数は、3 列では変わり、4 列では変わらない。
        for (columns, animated) in [(3, false), (4, false), (3, true)] {
            let rows = Self.makeRows(1_300)
            let layout = { (count: Int) in
                KsCollectionLayout.grid(columns: .fixed(count), rowSpacing: Self.rowSpacing)
            }
            let (controller, scroll, window) = await show(Settings(layout: layout(2)), rows: rows)
            defer { window.isHidden = true }
            await run(.item(1_200, .start), animated: false, scroll, controller)

            let settings = Settings(layout: layout(columns))
            let count = controller.processedCommandCount
            scroll.scrollTo(id: 700, position: .center, animated: animated)
            controller.update(configuration: makeConfiguration(settings, rows, scroll))
            await waitUntilProcessed(count + 1, controller)
            await waitUntilLanded(controller)
            await Support.settleLayout(controller)
            assertLanded(.item(700, .center), settings, controller, "\(columns) 列・動き \(animated)")
        }
    }

    func test一覧の大きさで列数が変わるのと同時の命令は変化の後の並びで着地する() async {
        // 向き別の列数では塊の件数が変わらず、幅で決まる列数では変わる。
        for (label, columns) in [
            ("塊は変わらない", KsGridColumns.fixed(portrait: 2, landscape: 5)),
            ("塊が変わる", .adaptive(minItemWidth: 120)),
        ] {
            for animated in [false, true] {
                let settings = Settings(layout: .grid(columns: columns, rowSpacing: Self.rowSpacing))
                let (controller, scroll, window) = await show(settings, rows: Self.makeRows(1_300))
                defer { window.isHidden = true }
                await run(.item(1_200, .start), animated: false, scroll, controller)

                let count = controller.processedCommandCount
                scroll.scrollTo(id: 700, position: .center, animated: animated)
                resize(window, controller, to: CGSize(width: 850, height: 400))
                // 動きを付けない命令は、新しい列数が解けた後、塊の組み直しや位置の復元の前に届く順にする。
                if !animated { window.layoutIfNeeded() }
                await waitUntilProcessed(count + 1, controller)
                await waitUntilLanded(controller)
                await Support.settleLayout(controller)
                assertLanded(.item(700, .center), settings, controller, "\(label)・動き \(animated)")
            }
        }
    }

    func test余白の変更と同時の命令は新しい余白の内側に着地する() async {
        // ヘッダーが見えている位置へ送る。余白の変更でヘッダーの枠を測り直した後も、行き先に留まる。
        let rows = Self.makeRows(300)
        let (controller, scroll, window) = await show(Settings(headerHeight: 80), rows: rows)
        defer { window.isHidden = true }
        let settings = Settings(top: 140, bottom: 10, headerHeight: 80)
        let count = controller.processedCommandCount
        scroll.scrollTo(id: 6, position: .end, animated: false)
        controller.update(configuration: makeConfiguration(settings, rows, scroll))
        await waitUntilProcessed(count + 1, controller)
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 110, accuracy: 109, "ヘッダーが見えていません")
        assertLanded(.item(6, .end), settings, controller, "余白の変更と同時")
    }

    func test0件の一覧で更新と同時の先頭への命令は前の位置へ戻されない() async {
        let settings = Settings(headerHeight: 1_200, paging: .endReached)
        let (controller, scroll, window) = await show(settings, rows: [])
        defer { window.isHidden = true }
        Support.scroll(controller, to: 200)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 200, accuracy: 0.5)
        let count = controller.processedCommandCount
        scroll.scrollToStart(animated: false)
        controller.update(configuration: makeConfiguration(settings, [], scroll))
        await waitUntilProcessed(count + 1, controller)
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5)
    }

    func test0件の一覧で大きさの変化と同時の先頭への命令は前の位置へ戻されない() async {
        let settings = Settings(headerHeight: 1_200, paging: .refreshing)
        for animated in [false, true] {
            let (controller, scroll, window) = await show(settings, rows: [])
            defer { window.isHidden = true }
            Support.scroll(controller, to: 200)
            let count = controller.processedCommandCount
            resize(window, controller, to: CGSize(width: 390, height: 600))
            scroll.scrollToStart(animated: animated)
            await waitUntilProcessed(count + 1, controller)
            await waitUntilLanded(controller)
            await Support.settleLayout(controller)
            XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5, "動き \(animated)")
        }
    }

    func test0件の一覧で大きさの変化と同時に取り直しが終わったら先頭を表示する() async {
        let (controller, scroll, window) = await show(Settings(headerHeight: 1_200, paging: .refreshing), rows: [])
        defer { window.isHidden = true }
        Support.scroll(controller, to: 200)
        resize(window, controller, to: CGSize(width: 390, height: 600))
        window.layoutIfNeeded()
        // 先頭を表示した後に、大きさの変化で遅らせた位置の復元が残っていると、前の位置へ戻る。
        controller.update(configuration: makeConfiguration(Settings(headerHeight: 1_200, paging: .idle), [], scroll))
        await Support.settleLayout(controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, 0, accuracy: 0.5)
    }

    // MARK: - 取りやめ

    func test続けて出した命令はその場から次の行き先へ動き存在しないIDへの命令は無視する() async {
        let (controller, scroll, window) = await show(Settings())
        defer { window.isHidden = true }
        scroll.scrollTo(id: 290)
        await waitUntilMoving(controller)
        let passed = controller.collectionView.contentOffset.y
        scroll.scrollTo(id: 20, position: .end)
        scroll.scrollTo(id: 99_999)
        await Support.waitUntil("次の命令", value: { controller.lastScrollTargetIdentifier }) { $0 == AnyHashable(20) }
        XCTAssertEqual(controller.collectionView.contentOffset.y, passed, accuracy: 3_000, "次の命令で位置が飛んでいます")
        XCTAssertGreaterThan(controller.collectionView.contentOffset.y, 0)
        await waitUntilLanded(controller)
        assertLanded(.item(20, .end), Settings(), controller, "最後の命令")
    }

    func test利用者の操作と画面から外れることと破棄で命令をやめる() async {
        let cases: [(String, (KsCollectionViewController<Row>, UIWindow) -> Void)] = [
            ("ドラッグの開始", { controller, _ in controller.scrollViewWillBeginDragging(controller.collectionView) }),
            ("ステータスバーのタップ", { controller, _ in
                XCTAssertTrue(controller.scrollViewShouldScrollToTop(controller.collectionView))
            }),
            ("並べ替えのドラッグの開始", { controller, _ in
                guard let indexPath = controller.collectionView.indexPathsForVisibleItems.min(),
                      let identifier = controller.dataSource.itemIdentifier(for: indexPath)
                else { return XCTFail("見えている項目がありません") }
                controller.beginReorderDrag(identifier: identifier.value)
            }),
            ("画面から外れる", { _, window in window.rootViewController = nil }),
            ("破棄", { controller, _ in controller.disconnect() }),
        ]
        for (label, stop) in cases {
            let (controller, scroll, window) = await show(Settings())
            defer { window.isHidden = true }
            scroll.scrollTo(id: 250)
            await waitUntilMoving(controller)
            stop(controller, window)
            await waitUntilLanded(controller)
            let stopped = controller.collectionView.contentOffset.y
            await Support.yield(for: .milliseconds(100))
            XCTAssertEqual(controller.collectionView.contentOffset.y, stopped, accuracy: 0.5, label)
            let target = expectedOffset(.item(250, .start), Settings(), controller)
            XCTAssertLessThan(stopped, target - 100, "\(label): 行き先まで動いています")
            controller.endReorderDrag()
        }
    }

    func test触れると命令をやめるが命令の時点で触れていた指では離すまで止めない() async {
        let (controller, scroll, window) = await show(Settings())
        defer { window.isHidden = true }
        object_setClass(controller.collectionView, KsTouchStubCollectionView.self)
        defer { KsTouchStubCollectionView.isTouched = false }

        // 触れたまま出した命令は、そのまま着く。
        KsTouchStubCollectionView.isTouched = true
        await run(.item(100, .start), animated: true, scroll, controller)
        assertLanded(.item(100, .start), Settings(), controller, "触れたまま出した命令")

        // 動いている間に離して触れ直すと、その場で止まる。
        scroll.scrollTo(id: 280)
        await waitUntilMoving(controller)
        KsTouchStubCollectionView.isTouched = false
        let released = controller.collectionView.contentOffset.y
        await Support.waitUntil("離した後の動き", value: { controller.collectionView.contentOffset.y }) { $0 > released }
        KsTouchStubCollectionView.isTouched = true
        await waitUntilLanded(controller)
        let target = expectedOffset(.item(280, .start), Settings(), controller)
        XCTAssertLessThan(controller.collectionView.contentOffset.y, target - 50, "触れても止まっていません")
    }

    func test画面に載っていない一覧への命令は動きを付けずに位置を合わせる() async {
        let (controller, scroll, window) = await show(Settings())
        defer { window.isHidden = true }
        window.rootViewController = nil
        let count = controller.processedCommandCount
        scroll.scrollTo(id: 150, position: .end)
        await waitUntilProcessed(count + 1, controller)
        XCTAssertFalse(controller.isCommandScrolling)
        assertLanded(.item(150, .end), Settings(), controller, "画面の外")
    }

    // MARK: - 部品

    // 1 つの一覧を使い回し、近い・遠い・戻る・端・高い項目への命令を続けて出して、着地の位置を確かめる。
    private func verifyLandings(
        _ settings: Settings,
        targets: [Target]? = nil,
        animated: Bool = false,
        safeTop: CGFloat = 0,
        label: String
    ) async {
        let targets = targets ?? [
            .item(20, .start), .item(40, .center), .item(65, .end), .item(250, .start), .item(100, .center),
            .item(Self.tallID, .center), .item(5, .start), .item(Self.tallID, .end), .item(Self.tallID, .start),
            .item(150, .end), .item(1, .center), .item(1, .end), .item(299, .start), .item(298, .center),
            .start, .end, .item(119, .start), .start,
        ]
        let (controller, scroll, window) = await show(settings, safeTop: safeTop)
        defer { window.isHidden = true }
        for target in targets {
            let recorder = KsScrollMotionRecorder(controller.collectionView)
            await run(target, animated: animated, scroll, controller)
            recorder.stop()
            assertLanded(target, settings, controller, "\(label)・\(target)")
            guard animated else { continue }
            XCTAssertGreaterThan(recorder.positions.count, 5, "途中の位置を経ていません (\(label)・\(target))")
            XCTAssertLessThan(recorder.largestReverseMovement, 1, "逆向きに動いています (\(label)・\(target))")
        }
    }

    private func run(
        _ target: Target,
        animated: Bool,
        _ scroll: KsScrollController,
        _ controller: KsCollectionViewController<Row>
    ) async {
        let count = controller.processedCommandCount
        switch target {
        case let .item(id, position): scroll.scrollTo(id: id, position: position, animated: animated)
        case .start: scroll.scrollToStart(animated: animated)
        case .end: scroll.scrollToEnd(animated: animated)
        }
        await waitUntilProcessed(count + 1, controller)
        await waitUntilLanded(controller)
        // 着いた後に戻しの動きや位置の復元が残っていれば、この間にずれる。
        await Support.yield(for: .milliseconds(17))
    }

    private func waitUntilProcessed(_ count: Int, _ controller: KsCollectionViewController<Row>) async {
        await Support.waitUntil("命令の処理", value: { controller.processedCommandCount }) { $0 >= count }
    }

    private func waitUntilLanded(_ controller: KsCollectionViewController<Row>) async {
        await Support.waitUntil("命令の終わり", value: { controller.isCommandScrolling }) { !$0 }
    }

    // 命令が動き出し、途中の位置まで来るのを待つ。
    private func waitUntilMoving(_ controller: KsCollectionViewController<Row>) async {
        let start = controller.collectionView.contentOffset.y
        await Support.waitUntil("動き出し", value: { controller.collectionView.contentOffset.y }) {
            controller.isCommandScrolling && abs($0 - start) > 20
        }
    }

    private func assertLanded(
        _ target: Target,
        _ settings: Settings,
        _ controller: KsCollectionViewController<Row>,
        _ label: String,
        line: UInt = #line
    ) {
        let expected = expectedOffset(target, settings, controller)
        XCTAssertEqual(controller.collectionView.contentOffset.y, expected, accuracy: 0.6, label, line: line)
    }

    // 一覧の寸法と余白から求めた、着地の表示位置。
    private func expectedOffset(
        _ target: Target,
        _ settings: Settings,
        _ controller: KsCollectionViewController<Row>
    ) -> CGFloat {
        let collectionView = controller.collectionView!
        let height = collectionView.bounds.height
        let inner = height - settings.top - settings.bottom
        let offset: CGFloat
        switch target {
        case .start:
            return 0
        case .end:
            offset = frame(of: controller.appliedItemIdentifiers.last, controller).maxY + settings.bottom - height
        case let .item(id, position):
            let frame = frame(of: AnyHashable(id), controller)
            if position == .center, frame.height <= inner {
                offset = frame.midY - settings.top - inner / 2
            } else if position == .end, frame.height <= inner {
                offset = frame.maxY + settings.bottom - height
            } else {
                let pinned = settings.pinsGroups
                    ? collectionView.safeAreaInsets.top + Self.groupHeaderHeight(id / 60)
                    : 0
                offset = frame.minY - max(settings.top, pinned)
            }
        }
        return min(max(offset, 0), Support.bottomOffset(in: controller))
    }

    private func frame(of identifier: AnyHashable?, _ controller: KsCollectionViewController<Row>) -> CGRect {
        guard
            let offset = controller.appliedItemIdentifiers.firstIndex(where: { $0 == identifier }),
            let frame = Support.itemFrame(offset: offset, in: controller)
        else {
            XCTFail("項目 \(String(describing: identifier)) がありません")
            return .zero
        }
        return frame
    }

    private func show(
        _ settings: Settings,
        rows: [Row]? = nil,
        safeTop: CGFloat = 0
    ) async -> (KsCollectionViewController<Row>, KsScrollController, UIWindow) {
        let rows = rows ?? Self.makeRows(300)
        let scroll = KsScrollController()
        let controller = KsCollectionViewController(configuration: makeConfiguration(settings, rows, scroll))
        controller.additionalSafeAreaInsets.top = safeTop
        let window = Support.show(controller, size: Self.size)
        await Support.waitForItems(rows.count, in: controller)
        await Support.waitUntil("列数に合わせた塊の組み直し", value: { controller.isApplyingSnapshot }) { !$0 }
        return (controller, scroll, window)
    }

    private func resize(_ window: UIWindow, _ controller: KsCollectionViewController<Row>, to size: CGSize) {
        controller.viewWillTransition(to: size, with: KsTransitionCoordinatorStub(containerView: window))
        window.frame = CGRect(origin: .zero, size: size)
    }

    private func makeConfiguration(
        _ settings: Settings,
        _ rows: [Row],
        _ scroll: KsScrollController
    ) -> KsCollectionConfiguration<Row> {
        var view = KsCollectionView(
            rows,
            layout: settings.layout,
            contentPadding: EdgeInsets(top: settings.top, leading: 10, bottom: settings.bottom, trailing: 20)
        ) { row in
            KsPagingFixedView(text: "\(row.id)", height: row.height)
        }
        if let height = settings.headerHeight {
            view = view.header { KsPagingFixedView(text: "ヘッダー", height: height) }
        }
        if let height = settings.footerHeight {
            view = view.footer { KsPagingFixedView(text: "フッター", height: height) }
        }
        if settings.pinsGroups {
            view = view.groups(by: \.group) { group, _ in
                KsPagingFixedView(text: "見出し \(group)", height: Self.groupHeaderHeight(group))
            }
        }
        if let paging = settings.paging {
            view = view.paging(paging, onLoadMore: {})
        }
        var configuration = view.configuration
        configuration.refresh = settings.refresh
        configuration.scrollController = scroll
        configuration.showsSeparators = false
        return configuration
    }

    // 高さの不揃いな行。`height` を渡すと高さを揃える。グループは識別子の 60 件ごとに分ける。
    private static func makeRows(_ count: Int, from start: Int = 0, height: CGFloat? = nil) -> [Row] {
        (start..<(start + count)).map { id in
            Row(id: id, height: height ?? (id == tallID ? 900 : 40 + CGFloat((id * 37) % 90)), group: id / 60)
        }
    }

    private static func groupHeaderHeight(_ group: Int) -> CGFloat {
        40 + CGFloat(group % 3) * 25
    }
}

// 指が触れている間を表す一覧。実際の指を使わずに、触れているかの値だけを差し替える。
private final class KsTouchStubCollectionView: UICollectionView {
    static var isTouched = false
    override var isTracking: Bool { Self.isTouched }
}
#endif
