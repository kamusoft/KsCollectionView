import CoreGraphics
import Foundation

// 命令のスクロールを 1 フレームずつ進める計算。長さと加減速は、標準のアニメーションつきのスクロールに合わせる。
//
// 行き先は毎フレーム渡し直す。行の高さは表示されたときに推定から実測へ変わり、行き先も今の位置も動くため、
// 残りの距離を残りの進みで割り直して、最後のフレームで必ず行き先に着ける。
internal struct KsCommandScroll {
    static let duration: TimeInterval = 0.3

    private var progress: CGFloat = 0

    var isFinished: Bool { progress >= 1 }

    // 始めてからの時間が `elapsed` のフレームの表示位置。
    mutating func nextOffset(from current: CGFloat, to target: CGFloat, elapsed: TimeInterval) -> CGFloat {
        let previous = progress
        progress = max(previous, Self.progress(at: elapsed))
        guard !isFinished else { return target }
        return current + (target - current) * (progress - previous) / (1 - previous)
    }

    private static func progress(at elapsed: TimeInterval) -> CGFloat {
        let ratio = min(max(elapsed / duration, 0), 1)
        return ratio < 1 ? CGFloat((1 - cos(.pi * ratio)) / 2) : 1
    }
}
