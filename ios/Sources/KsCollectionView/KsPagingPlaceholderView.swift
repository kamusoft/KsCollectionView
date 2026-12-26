import UIKit

// 項目が 0 件のときのページングの表示 (最初の読み込み中・失敗・空) を載せる入れ物。ルートのヘッダーとフッターの
// 間に、中身の一部として置く (core/ADR-0039)。置く位置と高さは、一覧の側が内容の座標で決める。
//
// ルートのヘッダー / フッターを宣言しない一覧では、上下の内側余白の分だけの空の枠と重なることがある。枠に
// 隠れて中の操作 (再試行) を押せなくならないよう、枠より手前に置く。
//
// 入れ物は一覧の幅いっぱいに広がり、中身は自然な大きさのまま横の中央に置く。中身の外のタッチは受けず、下の一覧へ通す。
internal final class KsPagingPlaceholderView: UIView {
    // 補助ビュー (グループの見出しは zIndex 2) とセルより手前、スクロールインジケータ (1,000) より奥に描く奥行き。
    static let zPosition: CGFloat = 500

    // 中身の大きさが変わったかもしれないときに呼ぶ。置き場を求め直させる。
    var onContentLayout: (() -> Void)?

    private var hostedView: UIView?
    // 中身の高さを最後に測った幅。
    private var measuredWidth: CGFloat = 0

    var hostedContentView: UIView? {
        hostedView
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        layer.zPosition = Self.zPosition
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) は使用しません")
    }

    // 中身の外のタッチは下の一覧へ通す。
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return hit === self ? nil : hit
    }

    // 上下の安全領域を中身へ渡さない。安全領域は置き場を求めるときに除くため、中身がさらに
    // 押し下げられないようにする。左右は変えずに渡す。
    override var safeAreaInsets: UIEdgeInsets {
        var insets = super.safeAreaInsets
        insets.top = 0
        insets.bottom = 0
        return insets
    }

    // 中身の内側の状態だけで大きさが変わったときも、ホスティングビューの大きさの変化でここを通る。
    override func layoutSubviews() {
        super.layoutSubviews()
        onContentLayout?()
    }

    // 指定した幅に置いたときの、中身の自然な高さ。中身を載せていなければ 0。
    func contentHeight(fittingWidth width: CGFloat) -> CGFloat {
        guard let hostedView else { return 0 }
        if measuredWidth != width {
            measuredWidth = width
            // 前の幅で折り返した大きさの控えを捨てさせる。捨てないと、幅が変わっても前の折り返しのまま描かれる。
            hostedView.invalidateIntrinsicContentSize()
        }
        return hostedView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
    }

    // 中身を差し替える。同じ構成を受け付けるホスティングビューは作り直さない。
    func configure(using configuration: UIContentConfiguration) {
        if let contentView = hostedView as? UIView & UIContentView,
           contentView.supports(configuration) {
            contentView.configuration = configuration
            return
        }
        hostedView?.removeFromSuperview()
        let view = configuration.makeContentView()
        view.translatesAutoresizingMaskIntoConstraints = false
        addSubview(view)
        NSLayoutConstraint.activate([
            view.centerXAnchor.constraint(equalTo: centerXAnchor),
            view.topAnchor.constraint(equalTo: topAnchor),
            view.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor),
            view.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor),
        ])
        hostedView = view
    }

    func clear() {
        hostedView?.removeFromSuperview()
        hostedView = nil
    }
}
