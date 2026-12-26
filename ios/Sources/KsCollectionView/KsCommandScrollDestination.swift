// スクロールの命令の行き先。項目は識別子で持ち、動いている間に配列や配置が変わっても同じ項目を追う。
internal enum KsCommandScrollDestination {
    case contentTop
    // フッターと余白を含む末尾。命令ではなく、末尾に留める差し替えの後の位置合わせに使う。
    case contentBottom
    case item(KsItemIdentifier, position: KsScrollPosition)
    // 末尾への命令。命令の時点で最後だった項目を、高さによらず下端で合わせる。
    case lastItem(KsItemIdentifier)

    // 行き先の項目。項目を指さない行き先では nil。
    var itemIdentifier: KsItemIdentifier? {
        switch self {
        case .contentTop, .contentBottom: nil
        case let .item(identifier, _), let .lastItem(identifier): identifier
        }
    }
}
