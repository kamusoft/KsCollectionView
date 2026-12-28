/// コレクションの表示形態です。
public struct KsCollectionLayout: Equatable, Sendable {
    internal enum Kind: Equatable, Sendable {
        case list
        case grid(KsGridColumns)
    }

    internal let kind: Kind

    /// 行と行の間隔です。
    public let rowSpacing: Double

    /// 列と列の間隔です。
    public let columnSpacing: Double

    /// グループとグループの間の間隔です。
    ///
    /// 前のグループの最終行と次のグループの見出しの間に入り、コンテンツ全体の先頭と末尾には入りません。
    /// グループを宣言しない場合は使われません。
    public let groupSpacing: Double

    /// グループの見出しと、そのグループの先頭行の間の間隔です。
    ///
    /// 見出しを宣言しない場合は使われません。行間 (``rowSpacing``) は行と行の間にだけ入り、
    /// 見出しの前後には入りません。
    public let headerItemSpacing: Double

    /// 1 列のリストを作成します。
    public static let list = KsCollectionLayout(kind: .list)

    /// 間隔を指定した 1 列のリストを作成します。
    ///
    /// 間隔はいずれも 0 以上の有限の値で指定します。省略した間隔は 0 です。負の値と有限でない値
    /// (NaN・無限大) は誤りで、一覧に渡して表示するときに、デバッグビルドでは停止して知らせ、
    /// リリースビルドでは警告を記録して 0 として表示します。
    public static func list(
        rowSpacing: Double = 0,
        groupSpacing: Double = 0,
        headerItemSpacing: Double = 0
    ) -> KsCollectionLayout {
        KsCollectionLayout(
            kind: .list,
            rowSpacing: rowSpacing,
            groupSpacing: groupSpacing,
            headerItemSpacing: headerItemSpacing
        )
    }

    /// グリッドを作成します。
    ///
    /// 間隔はいずれも 0 以上の有限の値で指定します。省略した間隔は 0 です。負の値と有限でない値
    /// (NaN・無限大) は誤りで、一覧に渡して表示するときに、デバッグビルドでは停止して知らせ、
    /// リリースビルドでは警告を記録して 0 として表示します。
    public static func grid(
        columns: KsGridColumns,
        rowSpacing: Double = 0,
        columnSpacing: Double = 0,
        groupSpacing: Double = 0,
        headerItemSpacing: Double = 0
    ) -> KsCollectionLayout {
        KsCollectionLayout(
            kind: .grid(columns),
            rowSpacing: rowSpacing,
            columnSpacing: columnSpacing,
            groupSpacing: groupSpacing,
            headerItemSpacing: headerItemSpacing
        )
    }

    private init(
        kind: Kind,
        rowSpacing: Double = 0,
        columnSpacing: Double = 0,
        groupSpacing: Double = 0,
        headerItemSpacing: Double = 0
    ) {
        // 誤った値もここでは受け取り、検知と縮退は、表示するときにエンジンが `invalidValueMessages` と
        // `replacingInvalidValues()` で行う (core/ADR-0011)。
        self.kind = kind
        self.rowSpacing = rowSpacing
        self.columnSpacing = columnSpacing
        self.groupSpacing = groupSpacing
        self.headerItemSpacing = headerItemSpacing
    }

    /// 誤った値を知らせる文面。空なら適正。
    internal var invalidValueMessages: [String] {
        var messages: [String] = []
        let spacingNames = [
            ("rowSpacing", rowSpacing),
            ("columnSpacing", columnSpacing),
            ("groupSpacing", groupSpacing),
            ("headerItemSpacing", headerItemSpacing),
        ]
        .filter { !Self.isValidSpacing($0.1) }
        .map(\.0)
        if !spacingNames.isEmpty {
            messages.append(
                "layout 値の \(spacingNames.joined(separator: ", ")) に負の値か有限でない値が指定されました。0 として表示します"
            )
        }
        if case let .grid(columns) = kind, let message = columns.invalidValueMessage {
            messages.append(message)
        }
        return messages
    }

    /// 誤った値を、表示を続けられる値に置き換えた layout 値。間隔は 0、列数と項目の最小幅は 1 にする。
    internal func replacingInvalidValues() -> KsCollectionLayout {
        let replacedKind: Kind = switch kind {
        case .list: .list
        case let .grid(columns): .grid(columns.replacingInvalidValues())
        }
        return KsCollectionLayout(
            kind: replacedKind,
            rowSpacing: Self.isValidSpacing(rowSpacing) ? rowSpacing : 0,
            columnSpacing: Self.isValidSpacing(columnSpacing) ? columnSpacing : 0,
            groupSpacing: Self.isValidSpacing(groupSpacing) ? groupSpacing : 0,
            headerItemSpacing: Self.isValidSpacing(headerItemSpacing) ? headerItemSpacing : 0
        )
    }

    private static func isValidSpacing(_ spacing: Double) -> Bool {
        spacing.isFinite && spacing >= 0
    }
}
