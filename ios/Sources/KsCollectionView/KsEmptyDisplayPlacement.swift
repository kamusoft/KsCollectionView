import CoreGraphics

// 項目が 0 件のときのページングの表示の置き場 (core/ADR-0039)。
//
// 表示は、項目が並ぶはずの場所 (ルートのヘッダーの枠の下端からフッターの枠の上端まで) に、中身の一部として
// 置く。枠には上下の内側余白を含む。ヘッダー・表示・フッターを並べても一覧の高さに満たないときは、足りない分だけ
// 場所を広げてフッターを下端まで下げ、表示を場所の真ん中に置く。満たすときは表示の分だけ場所を取り、上から順に並べる。
//
// 場所のうち上下の安全領域に重なる分は、真ん中を求める範囲から除く。ヘッダー / フッターを宣言していない側では、
// 収まらないときも表示が安全領域に隠れないよう、場所をその分だけ広げる。
//
// ヘッダーもフッターも宣言していない一覧で、表示が上下の安全領域の間に収まる間は、内側余白を見ずに
// 安全領域を除いた範囲の真ん中に置く。
internal struct KsEmptyDisplayPlacement: Equatable {
    // ルートのヘッダー / フッターの枠。
    struct Edge: Equatable {
        // 枠の高さ (その側の内側余白を含む)。枠がまだ測られていなければ推定の高さ。
        var height: CGFloat
        // その側の内側余白。
        var padding: CGFloat
        // 利用者がヘッダー / フッターを宣言しているか。宣言が無くても、内側余白の分の枠があることがある。
        var isDeclared: Bool
        // 一覧がその側の安全領域に重なっている長さ。
        var safeArea: CGFloat
    }

    // ヘッダーの枠とフッターの枠の間に空ける高さ。
    let slotHeight: CGFloat
    // 表示の上端 (内容の座標)。
    let displayTop: CGFloat

    init(containerHeight: CGFloat, header: Edge, footer: Edge, displayHeight: CGFloat) {
        let remaining = containerHeight - header.height - footer.height

        if !header.isDeclared, !footer.isDeclared {
            let safeHeight = containerHeight - header.safeArea - footer.safeArea
            if displayHeight <= safeHeight {
                slotHeight = max(0, remaining)
                displayTop = header.safeArea + (safeHeight - displayHeight) / 2
                return
            }
        }

        let leading = header.isDeclared ? 0 : max(0, header.safeArea - header.padding)
        let trailing = footer.isDeclared ? 0 : max(0, footer.safeArea - footer.padding)
        let needed = leading + displayHeight + trailing
        guard remaining >= needed else {
            slotHeight = needed
            displayTop = header.height + leading
            return
        }

        let slotBottom = header.height + remaining
        let areaTop = max(header.height, header.safeArea)
        let areaBottom = min(slotBottom, containerHeight - footer.safeArea)
        let centered = (areaTop + areaBottom - displayHeight) / 2
        slotHeight = remaining
        displayTop = min(max(centered, header.height + leading), slotBottom - trailing - displayHeight)
    }
}
