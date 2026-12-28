/// グリッドの列数の決め方です。
public struct KsGridColumns: Equatable, Sendable {
    internal enum Storage: Equatable, Sendable {
        case count(Int)
        case orientation(portrait: Int, landscape: Int)
        case adaptive(Double)
    }

    internal let storage: Storage

    /// 常に同じ列数を使います。
    ///
    /// 列数は 1 以上で指定します。0 以下の値は誤りで、一覧に渡して表示するときに、デバッグビルドでは
    /// 停止して知らせ、リリースビルドでは警告を記録して 1 列として表示します。
    public static func fixed(_ count: Int) -> KsGridColumns {
        KsGridColumns(storage: .count(count))
    }

    /// コンテナが縦長のときと横長のときで列数を切り替えます。
    ///
    /// 列数はどちらも 1 以上で指定します。0 以下の値は誤りで、一覧に渡して表示するときに、デバッグビルドでは
    /// 停止して知らせ、リリースビルドでは警告を記録して、誤った側の列数を 1 列として表示します。
    public static func fixed(portrait: Int, landscape: Int) -> KsGridColumns {
        KsGridColumns(storage: .orientation(portrait: portrait, landscape: landscape))
    }

    /// 各項目が最小幅以上になる範囲で列数を自動調整します。
    ///
    /// 最小幅はポイントで、0 より大きい値を指定します。0 以下の値と NaN は誤りで、一覧に渡して表示するときに、
    /// デバッグビルドでは停止して知らせ、リリースビルドでは警告を記録して 1 ポイントとして扱います。
    /// 1 ポイントに満たない値は 1 ポイントとして扱います。
    public static func adaptive(minItemWidth: Double) -> KsGridColumns {
        KsGridColumns(storage: .adaptive(minItemWidth))
    }

    /// 誤った値を知らせる文面。適正なら nil。
    internal var invalidValueMessage: String? {
        guard replacingInvalidValues() != self else { return nil }
        return switch storage {
        case let .count(count):
            "layout 値の列数に \(count) が指定されました。列数は 1 以上で指定してください。1 列として表示します"
        case let .orientation(portrait, landscape):
            "layout 値の列数に portrait: \(portrait), landscape: \(landscape) が指定されました。"
                + "列数は 1 以上で指定してください。0 以下の側を 1 列として表示します"
        case let .adaptive(minItemWidth):
            "layout 値の minItemWidth に \(minItemWidth) が指定されました。"
                + "minItemWidth は 0 より大きい値で指定してください。1 として表示します"
        }
    }

    /// 誤った値を 1 に置き換えた列数の決め方。
    ///
    /// 無限大の最小幅は置き換えない。どの幅の一覧でも 1 列に決まり、計算も破綻しないためである。
    internal func replacingInvalidValues() -> KsGridColumns {
        switch storage {
        case let .count(count):
            .fixed(max(1, count))
        case let .orientation(portrait, landscape):
            .fixed(portrait: max(1, portrait), landscape: max(1, landscape))
        case let .adaptive(minItemWidth):
            .adaptive(minItemWidth: minItemWidth > 0 ? minItemWidth : 1)
        }
    }
}
