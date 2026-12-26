import SwiftUI
import UIKit
import XCTest
@testable import KsCollectionView

@MainActor
final class KsTemplateRegistryTests: XCTestCase {
    private enum Kind: Hashable {
        case message
        case ad
    }

    override func setUp() {
        super.setUp()
        KsInvalidInput.reset()
    }

    override func tearDown() {
        KsInvalidInput.reset()
        super.tearDown()
    }

    func test値キーごとのテンプレートを登録する() {
        let templates: [KsTemplate<String, Kind>] = [
            KsTemplate(.message) { Text($0) },
            KsTemplate(.ad) { Text("広告: \($0)") },
        ]
        let registry = KsTemplateRegistry(templates: templates)

        XCTAssertTrue(registry.contains(AnyHashable(Kind.message)))
        XCTAssertTrue(registry.contains(AnyHashable(Kind.ad)))
        XCTAssertTrue(KsInvalidInput.reportedWarnings.isEmpty, "重複の無い登録を警告しています")
    }

    // 二重登録は不正入力。release では警告を残し、後の登録で表示を続ける。
    func testReleaseでは二重に登録したキーを後の登録で解決し警告する() {
        KsInvalidInput.assertsInDebug = false
        func makeTemplates() -> [KsTemplate<String, Kind>] {
            [
                KsTemplate(.message) { _ in Color.clear.frame(height: 10) },
                KsTemplate(.ad) { _ in Color.clear.frame(height: 20) },
                KsTemplate(.message) { _ in Color.clear.frame(height: 30) },
                KsTemplate(.message) { _ in Color.clear.frame(height: 40) },
            ]
        }
        let registry = KsTemplateRegistry(templates: makeTemplates())

        for (key, height) in [(Kind.message, 40), (.ad, 20)] as [(Kind, CGFloat)] {
            let host = UIHostingController(rootView: registry.content(for: AnyHashable(key), item: "項目"))
            XCTAssertEqual(host.sizeThatFits(in: CGSize(width: 320, height: 100)).height, height, accuracy: 0.01)
        }
        XCTAssertEqual(KsInvalidInput.reportedWarnings.count, 1, "警告が記録されていません")
        let warning = KsInvalidInput.reportedWarnings.first ?? ""
        XCTAssertTrue(warning.contains(": message。"), "二重に登録したキーの名前が違います (\(warning))")

        // 画面の描き直しのたびに登録し直しても、同じ警告は繰り返さない。
        _ = KsTemplateRegistry(templates: makeTemplates())
        XCTAssertEqual(KsInvalidInput.reportedWarnings.count, 1, "同じ警告を繰り返しました")
    }

    func test単一テンプレートは専用キーで解決できる() {
        let registry = KsTemplateRegistry<String>(content: { Text($0) })

        XCTAssertTrue(registry.contains(AnyHashable(KsSingleTemplateKey.value)))
    }

    #if !DEBUG
    func testReleaseでは未登録キーを空セルへ解決する() {
        let templates: [KsTemplate<String, Kind>] = [
            KsTemplate(.message) { Text($0) },
        ]
        let registry = KsTemplateRegistry(templates: templates)

        let content = registry.content(for: AnyHashable(Kind.ad), item: "未登録")
        let host = UIHostingController(rootView: content)
        let size = host.sizeThatFits(in: CGSize(width: 320, height: 100))

        XCTAssertEqual(size.height, 1, accuracy: 0.01)
    }
    #endif
}
