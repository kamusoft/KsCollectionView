import SwiftUI
import os

internal struct KsTemplateRegistry<Item> {
    private let templates: [AnyHashable: (Item) -> AnyView]
    private let fallback: (Item) -> AnyView
    private let logger = Logger(subsystem: "jp.kamusoft.kscollectionview", category: "template")

    // 重複したテンプレートキーは不正入力 (core/ADR-0011)。知らせたうえで、後勝ちで 1 件へ畳んで表示を続ける。
    @MainActor
    init<Key: Hashable>(templates: [KsTemplate<Item, Key>]) {
        self.templates = Dictionary(
            templates.map { (AnyHashable($0.key), $0.content) },
            uniquingKeysWith: { _, latest in latest }
        )
        fallback = { _ in AnyView(EmptyView().frame(height: 1)) }
        if self.templates.count != templates.count {
            KsInvalidInput.report(
                "同じキーに複数のテンプレートが登録されています: \(Self.duplicatedKeyNames(in: templates))。後の登録を採用して表示します"
            )
        }
    }

    init<Content: View>(content: @escaping (Item) -> Content) {
        templates = [AnyHashable(KsSingleTemplateKey.value): { AnyView(content($0)) }]
        fallback = { _ in AnyView(EmptyView().frame(height: 1)) }
    }

    func content(for key: AnyHashable, item: Item) -> AnyView {
        guard let content = templates[key] else {
            #if DEBUG
            assertionFailure("キー \(String(describing: key)) に対応するテンプレートが登録されていません")
            #else
            logger.warning("未登録のテンプレートキーを空セルで表示します: \(String(describing: key), privacy: .public)")
            #endif
            return fallback(item)
        }
        return content(item)
    }

    func contains(_ key: AnyHashable) -> Bool {
        templates[key] != nil
    }

    // 2 回以上登録されたキーの名前。最初に重なった順に、1 つのキーを 1 度だけ並べる。
    private static func duplicatedKeyNames<Key: Hashable>(in templates: [KsTemplate<Item, Key>]) -> String {
        var counts: [Key: Int] = [:]
        return templates.compactMap { template -> String? in
            counts[template.key, default: 0] += 1
            return counts[template.key] == 2 ? String(describing: template.key) : nil
        }
        .joined(separator: ", ")
    }
}
