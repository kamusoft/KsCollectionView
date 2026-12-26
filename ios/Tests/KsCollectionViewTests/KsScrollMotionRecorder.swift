#if canImport(UIKit)
import UIKit
@testable import KsCollectionView

// 動いている間の見え方を、画面の更新ごとに記録する。見えている同じ項目の画面上の位置の差で、動きの向きを測る。
// 表示位置の値は行の高さの解き直しでも変わるため、向きの判定には使わない。
@MainActor
final class KsScrollMotionRecorder {
    // 1 フレームごとの、項目の画面上の動き (上へ動けば負)。動かなかったフレームは入れない。
    private(set) var movements: [CGFloat] = []
    // 通った表示位置。遠くへ送る間は 1 フレームで画面の項目がすべて入れ替わって動きを測れないため、途中の位置を
    // 経たことはこちらで確かめる。
    private(set) var positions: Set<CGFloat> = []
    // 見えているセルの、画面に描かれている位置と置き場の差のうち、いちばん大きいもの。セルが離れた位置から
    // 滑り込む間は大きくなる。
    private(set) var largestDisplacement: CGFloat = 0
    // 記録したフレームの数。
    private(set) var frameCount = 0
    private let collectionView: UICollectionView
    // 命令の向き。下へ送るなら 1、上へ送るなら -1。渡さなければ、記録した動きの合計から決める。
    private let direction: CGFloat?
    private var link: CADisplayLink?
    private var previous: [KsItemIdentifier: CGFloat] = [:]

    // 作った時点の見え方から記録を始める。更新の前に作れば、更新の瞬間の動きも数える。
    init(_ collectionView: UICollectionView, direction: CGFloat? = nil) {
        self.collectionView = collectionView
        self.direction = direction
        let target = KsDisplayLinkTarget { [weak self] _ in self?.record() }
        let link = CADisplayLink(target: target, selector: #selector(KsDisplayLinkTarget.frame(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
        record()
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    // 命令の向きと逆へ動いたフレームの、いちばん大きい動き。
    var largestReverseMovement: CGFloat {
        // 下へ送ると、項目は画面の上で上へ動く。
        let forward: CGFloat = direction.map { -$0 } ?? (movements.reduce(0, +) < 0 ? -1 : 1)
        return movements.map { -$0 * forward }.max().map { max(0, $0) } ?? 0
    }

    // 画面に出る位置を見るため、レイアウトを済ませてから記録する。表示位置を変えた直後は、新しく見える行の高さが
    // まだ推定で、レイアウトで行がもう一度動く。
    func record() {
        collectionView.layoutIfNeeded()
        frameCount += 1
        let bounds = collectionView.bounds
        positions.insert(bounds.minY)
        // 載ったばかりのセルの描かれている位置はまだ届いていないため、動きの付いたセルだけを見る。
        for cell in collectionView.visibleCells where cell.layer.animationKeys()?.isEmpty == false {
            guard let presented = cell.layer.presentation() else { continue }
            largestDisplacement = max(largestDisplacement, abs(presented.frame.minY - cell.frame.minY))
        }
        // 項目は識別子で見分ける。配列の番号では、前への追加や削除の前後で別の項目と比べてしまう。
        let dataSource = collectionView.dataSource as? UICollectionViewDiffableDataSource<KsSectionID, KsItemIdentifier>
        var current: [KsItemIdentifier: CGFloat] = [:]
        for indexPath in collectionView.indexPathsForVisibleItems {
            guard
                let cell = collectionView.cellForItem(at: indexPath),
                cell.frame.intersects(bounds),
                let identifier = dataSource?.itemIdentifier(for: indexPath)
            else {
                continue
            }
            current[identifier] = cell.frame.minY - bounds.minY
        }
        let shared = current.keys.filter { previous[$0] != nil }
        let nearest = shared.min { abs(current[$0]! - bounds.height / 2) < abs(current[$1]! - bounds.height / 2) }
        if let nearest, let position = current[nearest], let last = previous[nearest], abs(position - last) > 0.4 {
            movements.append(position - last)
        }
        previous = current
    }
}
#endif
