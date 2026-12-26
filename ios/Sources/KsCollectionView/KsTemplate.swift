import SwiftUI

/// 値キーに対応するセルの表示内容です。
public struct KsTemplate<Item, Key: Hashable> {
    internal let key: Key
    internal let content: (Item) -> AnyView

    /// キーと、そのキーを持つ項目の表示内容を登録します。
    ///
    /// 1 つの一覧の中では、同じキーを 1 度だけ登録します。二重の登録は誤りで、デバッグビルドでは停止して
    /// 知らせ、リリースビルドでは警告を記録して後の登録で表示します。
    public init<Content: View>(
        _ key: Key,
        @ViewBuilder content: @escaping (Item) -> Content
    ) {
        self.key = key
        self.content = { AnyView(content($0)) }
    }
}
