package jp.kamusoft.kscollectionview

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection

/**
 * 項目が 0 件のときのページングの表示の置き場 (core/ADR-0039)。長さはすべてピクセル。
 *
 * 表示は、項目が並ぶはずの場所 (ルートのヘッダーの下端からフッターの上端まで。無い側は `contentPadding` の
 * 内側の端) に、中身の一部として置く。ヘッダー・表示・フッターを並べても一覧の高さに満たないときは、
 * フッターを下端まで下げ、表示を残りの場所の真ん中に置く。満たすときは上から順に並べる。
 *
 * 場所のうち上下の安全領域に重なる分は、真ん中を求める範囲から除く。ヘッダー / フッターを宣言していない側では、
 * 収まらないときも表示が安全領域に隠れないよう、表示の前後に安全領域の分を空ける。
 *
 * ヘッダーもフッターも宣言していない一覧で、表示が上下の安全領域の間に収まる間は、`contentPadding` を見ずに
 * 安全領域を除いた範囲の真ん中に置く。
 *
 * @property containerHeight 一覧の高さ
 * @property paddingTop 上の `contentPadding`
 * @property paddingBottom 下の `contentPadding`
 * @property safeTop 一覧が上端の安全領域に重なっている長さ
 * @property safeBottom 一覧が下端の安全領域に重なっている長さ
 * @property hasHeader ルートのヘッダーを宣言しているか
 * @property hasFooter ルートのフッターを宣言しているか
 */
internal data class KsEmptyDisplayPlacement(
    val containerHeight: Int,
    val paddingTop: Int,
    val paddingBottom: Int,
    val safeTop: Int,
    val safeBottom: Int,
    val hasHeader: Boolean,
    val hasFooter: Boolean,
) {
    /** 上下の安全領域を除いた高さ。 */
    val safeHeight: Int = (containerHeight - safeTop - safeBottom).coerceAtLeast(0)

    /** `contentPadding` の内側の高さ。 */
    private val innerHeight: Int = (containerHeight - paddingTop - paddingBottom).coerceAtLeast(0)

    /** 表示の前に空ける長さ。 */
    private val leading: Int = if (hasHeader) 0 else (safeTop - paddingTop).coerceAtLeast(0)

    /** 表示の後に空ける長さ。 */
    private val trailing: Int = if (hasFooter) 0 else (safeBottom - paddingBottom).coerceAtLeast(0)

    /** ヘッダーとフッターの高さが分かっているときの、表示がスクロールせずに使える高さ。 */
    fun availableHeight(headerHeight: Int, footerHeight: Int): Int =
        if (!hasHeader && !hasFooter) {
            safeHeight
        } else {
            (innerHeight - headerHeight - footerHeight - leading - trailing).coerceAtLeast(0)
        }

    /** 高さ [displayHeight] の表示を載せる lazy の項目の高さ。 */
    fun itemHeight(displayHeight: Int): Int =
        if (ignoresPadding(displayHeight)) innerHeight else leading + displayHeight + trailing

    /** 高さ [displayHeight] の表示の上端の、lazy の項目の上端からの位置。 */
    fun displayOffsetInItem(displayHeight: Int): Int =
        if (ignoresPadding(displayHeight)) safeTop + (safeHeight - displayHeight) / 2 - paddingTop else leading

    /**
     * 全体が一覧に収まるときの、表示を載せる項目の上端の位置 (`contentPadding` の内側の上端から)。
     *
     * @param itemHeight 項目の高さ ([itemHeight] が返した値)
     */
    fun itemTop(headerHeight: Int, itemHeight: Int, footerHeight: Int): Int {
        val slotBottom = innerHeight - footerHeight
        val areaTop = maxOf(headerHeight, safeTop - paddingTop)
        val areaBottom = minOf(slotBottom, containerHeight - safeBottom - paddingTop)
        val displayHeight = itemHeight - leading - trailing
        val centered = (areaTop + areaBottom - displayHeight) / 2 - leading
        return centered.coerceAtMost(slotBottom - itemHeight).coerceAtLeast(headerHeight)
    }

    private fun ignoresPadding(displayHeight: Int): Boolean =
        !hasHeader && !hasFooter && displayHeight <= safeHeight
}

/**
 * ルートのヘッダー / フッターの、最後に測った高さ (ピクセル)。まだ測っていなければ null。
 *
 * 残りの場所いっぱいに広がる 0 件の表示に、使える高さを渡すために持つ。測定の中で書き、表示の測定の中で読む
 * ため、値が変わると表示が測り直される。
 */
@Stable
internal class KsRootSlotHeights {
    private var headerHeight by mutableIntStateOf(KsUnmeasuredHeight)
    private var footerHeight by mutableIntStateOf(KsUnmeasuredHeight)

    /** 0 件の表示を載せた項目の、最後に測った高さ。位置を求めるときにだけ読むため、変化を通知しない。 */
    var emptyDisplay: Int = 0

    val header: Int? get() = headerHeight.takeIf { it != KsUnmeasuredHeight }
    val footer: Int? get() = footerHeight.takeIf { it != KsUnmeasuredHeight }

    /** ヘッダーに付け、測った高さを控える修飾。 */
    val headerModifier: Modifier = Modifier.layout { measurable, constraints ->
        val placeable = measurable.measure(constraints)
        headerHeight = placeable.height
        layout(placeable.width, placeable.height) { placeable.place(0, 0) }
    }

    /** フッターに付け、測った高さを控える修飾。 */
    val footerModifier: Modifier = Modifier.layout { measurable, constraints ->
        val placeable = measurable.measure(constraints)
        footerHeight = placeable.height
        layout(placeable.width, placeable.height) { placeable.place(0, 0) }
    }
}

private const val KsUnmeasuredHeight = -1

/** 一覧の大きさ・余白・安全領域から、0 件の表示の置き場を求める材料。 */
internal class KsEmptyDisplayMetrics(
    private val containerWidth: Int,
    private val containerHeight: Int,
    private val contentPadding: PaddingValues,
    private val layoutDirection: LayoutDirection,
    private val safeArea: KsTopSafeArea,
    private val heights: KsRootSlotHeights,
    private val hasHeader: Boolean,
    private val hasFooter: Boolean,
) {
    /** 安全領域との重なりは snapshot state のため、測定の中で呼ぶ。 */
    fun placement(density: Density): KsEmptyDisplayPlacement = with(density) {
        KsEmptyDisplayPlacement(
            containerHeight = containerHeight,
            paddingTop = contentPadding.calculateTopPadding().roundToPx(),
            paddingBottom = contentPadding.calculateBottomPadding().roundToPx(),
            safeTop = safeArea.overlapPx(),
            safeBottom = safeArea.bottomOverlapPx(),
            hasHeader = hasHeader,
            hasFooter = hasFooter,
        )
    }

    /**
     * 0 件の表示を載せる項目の修飾。中身を一覧の幅いっぱいで測り、置き場に合わせた高さの項目にする。
     *
     * 中身に渡す高さの上限は、残りの場所の高さと中身の自然な高さの大きい方にする。残りの場所いっぱいに広がる
     * 中身はちょうど収まり、それより高い中身は切り詰めずに一覧ごとスクロールさせるため。上限を無しにしないのは、
     * 縦にスクロールする中身が高さの上限を必要とするためである。
     */
    fun displayModifier(): Modifier = Modifier.layout { measurable, constraints ->
        val placement = placement(this)
        // フッターの高さがまだ分からない間は 1 ピクセルを空けておき、フッターが組み立てられて測られるようにする。
        val footerHeight = if (hasFooter) heights.footer ?: 1 else 0
        val headerHeight = if (hasHeader) heights.header ?: 0 else 0
        val available = placement.availableHeight(headerHeight, footerHeight)
        val natural = measurable.naturalHeightOrNull(containerWidth)
        val maxHeight = when {
            natural != null -> maxOf(natural, available)
            // 自然な高さが分からない中身には、残りの場所の高さを渡す (広がる中身がフッターを押し出さないように)。
            // 高いヘッダーで残りがわずかなときは、中の操作まで見えなくなるため、見えている範囲の高さを渡す。
            available * 2 >= placement.safeHeight -> available
            else -> placement.safeHeight
        }
        val placeable = measurable.measure(
            Constraints(minWidth = containerWidth, maxWidth = containerWidth, minHeight = 0, maxHeight = maxHeight),
        )
        val offset = placement.displayOffsetInItem(placeable.height)
        // 左右の余白で狭めず、一覧の幅いっぱいに置く。
        val left = contentPadding.calculateLeftPadding(layoutDirection).roundToPx()
        val itemHeight = placement.itemHeight(placeable.height)
        heights.emptyDisplay = itemHeight
        layout(constraints.maxWidth, itemHeight) {
            placeable.place(-left, offset)
        }
    }

    /**
     * 0 件の一覧の行の並べ方。ヘッダー・表示・フッターの全体が一覧に収まるときだけ、`LazyVerticalGrid` が呼ぶ。
     * 収まらないときは呼ばれず、上から順に並ぶ。
     */
    val arrangement: Arrangement.Vertical = object : Arrangement.Vertical {
        override fun Density.arrange(totalSize: Int, sizes: IntArray, outPositions: IntArray) {
            val displayLine = if (hasHeader) 1 else 0
            val header = if (hasHeader) sizes.firstOrNull() ?: 0 else 0
            val display = sizes.getOrNull(displayLine) ?: 0
            val footer = sizes.getOrNull(displayLine + 1) ?: 0
            sizes.indices.forEach { line ->
                outPositions[line] = when (line) {
                    displayLine -> placement(this).itemTop(header, display, footer)
                    displayLine + 1 -> totalSize - footer
                    else -> 0
                }
            }
        }
    }
}

/**
 * 幅 [width] のときの中身の自然な高さ。大きさを後から決める部品 (`BoxWithConstraints`・`LazyColumn` など) を
 * 含む中身は、測る前に高さを答えられないため null。
 */
private fun Measurable.naturalHeightOrNull(width: Int): Int? = try {
    maxIntrinsicHeight(width)
} catch (_: IllegalStateException) {
    null
}
