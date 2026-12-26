#if canImport(UIKit)
import OSLog
import SwiftUI
import XCTest
@testable import KsCollectionView

/// 不正入力の窓口が、リリースビルドと同じ縮退の経路で警告をログに出すことと、layout 値の誤りが表示するときに
/// この窓口を通って表示を続けることを確かめる。
@MainActor
final class KsInvalidInputTests: XCTestCase {
    override func setUp() {
        super.setUp()
        KsInvalidInput.reset()
    }

    override func tearDown() {
        KsInvalidInput.reset()
        super.tearDown()
    }

    // どの機能の誤りも、利用者の入力の誤りを表す category に出る (画像の category には出ない)。
    func test不正入力の警告は入力の誤りのcategoryに出る() throws {
        KsInvalidInput.assertsInDebug = false
        let start = Date().addingTimeInterval(-1)
        let message = "不正入力のログの category の確認 \(UUID().uuidString)"
        KsInvalidInput.report(message)

        let store = try OSLogStore(scope: .currentProcessIdentifier)
        let entries = try store.getEntries(at: store.position(date: start))
            .compactMap { $0 as? OSLogEntryLog }
            .filter { $0.subsystem == "jp.kamusoft.kscollectionview" && $0.composedMessage == message }
        XCTAssertEqual(entries.count, 1, "警告がログに 1 件だけ出ていません")
        XCTAssertEqual(entries.first?.category, "input")
    }

    // MARK: - layout 値の誤り

    // 誤った layout 値と、代わりに表示する layout 値、警告に入る名前の組。
    private struct InvalidLayoutCase {
        let layout: KsCollectionLayout
        let shown: KsCollectionLayout
        let warnedNames: [String]
    }

    private static let invalidLayoutCases: [InvalidLayoutCase] = {
        var cases: [InvalidLayoutCase] = []
        for value in [-8, .nan, .infinity, -.infinity] as [Double] {
            cases.append(InvalidLayoutCase(
                layout: .list(rowSpacing: value, groupSpacing: value, headerItemSpacing: value),
                shown: .list,
                warnedNames: ["rowSpacing", "groupSpacing", "headerItemSpacing"]
            ))
            cases.append(InvalidLayoutCase(
                layout: .grid(columns: .adaptive(minItemWidth: 120), columnSpacing: value),
                shown: .grid(columns: .adaptive(minItemWidth: 120)),
                warnedNames: ["columnSpacing"]
            ))
        }
        // 最小の幅 -8 と列の間隔 8 の組は、置き換えずに割ると 0 での割り算になる。
        for (minItemWidth, columnSpacing) in [(0, 0), (-8, 8), (-8, 0), (.nan, 8), (-.infinity, 0)] as [(Double, Double)] {
            cases.append(InvalidLayoutCase(
                layout: .grid(columns: .adaptive(minItemWidth: minItemWidth), columnSpacing: columnSpacing),
                shown: .grid(columns: .adaptive(minItemWidth: 1), columnSpacing: columnSpacing),
                warnedNames: ["minItemWidth"]
            ))
        }
        for count in [0, -3] {
            cases.append(InvalidLayoutCase(
                layout: .grid(columns: .fixed(count)),
                shown: .grid(columns: .fixed(1)),
                warnedNames: ["列数"]
            ))
        }
        cases.append(InvalidLayoutCase(
            layout: .grid(columns: .fixed(portrait: 2, landscape: 0), rowSpacing: .nan),
            shown: .grid(columns: .fixed(portrait: 2, landscape: 1)),
            warnedNames: ["rowSpacing", "列数"]
        ))
        return cases
    }()

    func testReleaseでは誤ったlayout値を最初の表示で置き換えて警告する() async {
        KsInvalidInput.assertsInDebug = false
        for invalid in Self.invalidLayoutCases {
            let expected = await shownFrames(of: KsCollectionViewController(configuration: makeConfiguration(invalid.shown)))
            KsInvalidInput.reset()
            KsInvalidInput.assertsInDebug = false

            let controller = KsCollectionViewController(configuration: makeConfiguration(invalid.layout))
            let actual = await shownFrames(of: controller)

            XCTAssertEqual(actual, expected, "\(invalid.layout) の配置が違います")
            assertWarned(invalid)
        }
    }

    func testReleaseでは誤ったlayout値を表示中の差し替えでも置き換えて警告する() async {
        KsInvalidInput.assertsInDebug = false
        for invalid in Self.invalidLayoutCases {
            let expected = await shownFrames(of: KsCollectionViewController(configuration: makeConfiguration(invalid.shown)))
            KsInvalidInput.reset()
            KsInvalidInput.assertsInDebug = false

            let controller = KsCollectionViewController(
                configuration: makeConfiguration(.grid(columns: .fixed(3), rowSpacing: 5, groupSpacing: 7))
            )
            let window = KsPagingTestSupport.show(controller, size: Self.size)
            defer { window.isHidden = true }
            await KsPagingTestSupport.waitForItems(Self.itemCount, in: controller)
            XCTAssertTrue(KsInvalidInput.reportedWarnings.isEmpty, "正しい layout 値を警告しています")

            controller.update(configuration: makeConfiguration(invalid.layout))

            await KsPagingTestSupport.waitUntil("\(invalid.layout) への差し替え", value: { self.frames(in: controller) }) {
                $0 == expected
            }
            assertWarned(invalid)
        }
    }

    // MARK: - 部品

    private static let size = CGSize(width: 390, height: 844)
    private static let itemCount = 8

    private func assertWarned(
        _ invalid: InvalidLayoutCase,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let warnings = KsInvalidInput.reportedWarnings
        for name in ["rowSpacing", "columnSpacing", "groupSpacing", "headerItemSpacing", "minItemWidth", "列数"] {
            XCTAssertEqual(
                warnings.contains { $0.contains(name) },
                invalid.warnedNames.contains(name),
                "\(invalid.layout) の警告の \(name) の有無が違います (\(warnings))",
                file: file,
                line: line
            )
        }
    }

    // 見出しつきの 2 つのグループに分けた構成。4 種類の間隔のどれも配置に現れる。
    private func makeConfiguration(_ layout: KsCollectionLayout) -> KsCollectionConfiguration<KsPagingRow> {
        var configuration = KsCollectionConfiguration(
            items: (0..<Self.itemCount).map { KsPagingRow(id: $0, group: $0 / 4) },
            id: { AnyHashable($0.id) },
            templateKey: { _ in AnyHashable(KsSingleTemplateKey.value) },
            registry: KsTemplateRegistry { KsPagingFixedView(text: "\($0.id)", height: 40) },
            layout: layout,
            contentPadding: EdgeInsets(),
            showsSeparators: false
        )
        configuration.grouping = KsGrouping(
            value: { AnyHashable($0.group) },
            valueSource: AnyHashable("group"),
            header: { _, _ in AnyView(KsPagingFixedView(text: "見出し", height: 30)) },
            pinsHeaders: true
        )
        return configuration
    }

    private func shownFrames(of controller: KsCollectionViewController<KsPagingRow>) async -> [CGRect] {
        let window = KsPagingTestSupport.show(controller, size: Self.size)
        defer { window.isHidden = true }
        await KsPagingTestSupport.waitForItems(Self.itemCount, in: controller)
        await KsPagingTestSupport.waitUntil("項目の高さの確定", value: { self.frames(in: controller) }) { frames in
            frames.count == Self.itemCount && frames.allSatisfy { $0.height == 40 }
        }
        return frames(in: controller)
    }

    // 項目の位置。割り切れない列の幅の誤差を比べないよう、0.01 の位に丸める。
    private func frames(in controller: KsCollectionViewController<KsPagingRow>) -> [CGRect] {
        controller.collectionView.layoutIfNeeded()
        return (0..<Self.itemCount).compactMap { offset in
            KsPagingTestSupport.itemFrame(offset: offset, in: controller).map { frame in
                func rounded(_ value: CGFloat) -> CGFloat { (value * 100).rounded() / 100 }
                return CGRect(
                    x: rounded(frame.minX),
                    y: rounded(frame.minY),
                    width: rounded(frame.width),
                    height: rounded(frame.height)
                )
            }
        }
    }
}
#endif
