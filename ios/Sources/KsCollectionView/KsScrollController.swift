import Foundation
import os

/// コレクションへスクロール命令を送るハンドルです。
@MainActor
public final class KsScrollController {
    private weak var receiver: (any KsScrollCommandReceiver)?
    private let logger = Logger(subsystem: "jp.kamusoft.kscollectionview", category: "scroll")

    public init() {}

    /// 指定した ID の項目へスクロールします。
    ///
    /// 項目は、上下の `contentPadding` を除いた範囲の `position` の位置に現れます。スクロールできる範囲の端を
    /// 越える位置には動かず、端で止まります。存在しない ID を指定したときは何も起きません。
    public func scrollTo(
        id: some Hashable,
        position: KsScrollPosition = .start,
        animated: Bool = true
    ) {
        receiver?.receive(.item(id: AnyHashable(id), position: position, animated: animated))
    }

    /// コンテンツの先頭へスクロールします。上の `contentPadding` とルートのヘッダーも見える位置です。
    public func scrollToStart(animated: Bool = true) {
        receiver?.receive(.start(animated: animated))
    }

    /// コンテンツの末尾へスクロールします。
    ///
    /// 最後の項目の下端を、項目の高さによらず、下の `contentPadding` を除いた範囲の末尾に合わせます。
    /// ルートのフッターは、その下に続きます。
    public func scrollToEnd(animated: Bool = true) {
        receiver?.receive(.end(animated: animated))
    }

    internal func attach(_ receiver: any KsScrollCommandReceiver) {
        if let current = self.receiver, current !== receiver {
            #if DEBUG
            logger.warning("1 つの KsScrollController が複数のコレクションへ接続されました。最後の接続を使用します。")
            #endif
        }
        self.receiver = receiver
    }

    internal func detach(_ receiver: any KsScrollCommandReceiver) {
        guard self.receiver === receiver else { return }
        self.receiver = nil
    }
}
