package jp.kamusoft.kscollectionview

import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.foundation.gestures.animateScrollBy
import androidx.compose.foundation.gestures.scrollBy
import androidx.compose.foundation.lazy.grid.LazyGridItemInfo
import androidx.compose.foundation.lazy.grid.LazyGridState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue

/**
 * 配列の差し替えと列数の変化で、`LazyGridState` の既定の位置の保ち方を補う。
 *
 * `LazyGridState` は、表示範囲の先頭の項目のキーでスクロール位置を保つ。これには次の 2 つの
 * 食い違いがあり、ここで補う。
 *
 * - 先頭を表示中に配列の先頭へ項目を挿入すると、元の先頭の項目を表示範囲の先頭に保つため、
 *   挿入した項目が表示範囲の上に外れて見えない。末尾を表示中に配列の末尾へ挿入したときも、
 *   挿入した項目が表示範囲の下に外れる。端を表示中の端への挿入は、表示範囲を端に留める (core/ADR-0018)。
 *   先頭では表示範囲を先頭に要求し直す (挿入した項目がフェードで現れ、元の項目は配置の
 *   アニメーションで後ろへずれる)。末尾では、挿入を反映した次のフレームから表示範囲を末尾まで
 *   なめらかに送り ([followEnd])、挿入した項目はフェードで現れる。先頭も表示していたとき (全体が収まる
 *   一覧) の末尾への挿入は、足した分が表示範囲の高さに収まるときだけ末尾へ送り、収まらなければ先頭のままにする
 * - 見出しを上端に固定しているとき、表示範囲の先頭の項目は固定中の見出しの裏に隠れた項目になる。
 *   列数が変わるとその項目が先頭に保たれ、見出しの下に見えていた項目が動く。列数が変わったときは、
 *   見出しのすぐ下に見えていた項目を見出しのすぐ下に戻す
 *
 * - ページングを付けた一覧では、差し替えの直前のページングの状態で置き方を変える (core/ADR-0021)。
 *   直前が取り直し中なら、位置によらず表示範囲をコンテンツの先頭にする。直前が終端以外なら、末尾を
 *   表示中の末尾への挿入でも末尾へ送らない。直前が終端なら上の規則のまま。0 件から項目が届いたときは、
 *   先頭を表示していれば先頭のまま、下へスクロールしていれば 0 件の表示があった場所から項目を見せる。
 *   直前の状態は、前回の反映時に渡されたページングの状態 (ページングを付けていなかったなら無し) とする
 * - Pull to Refresh で始めた取り直しの間 (取り直しの処理を呼んでから、インジケータを出し終えるまで) に
 *   届いた差し替えは、直前の状態とページングの有無によらず、表示範囲をコンテンツの先頭にする。取得が
 *   すぐ終わり、取り直し中と差し替えが 1 回の反映にまとまっても先頭にするため
 * - 0 件のまま取り直しが終わったときも、成功・失敗と配列の作り直しの有無によらず、表示範囲をコンテンツの
 *   先頭にする。0 件のままでは差し替えが起きず、配列の変化からは終わりが分からないため、状態と
 *   インジケータから終わりを見分ける ([endsEmptyRefresh])
 *
 * 判定には差し替え・変化の直前の配置 ([LazyGridState.layoutInfo]) を使うため、新しい配置を測る
 * 前 (コンポジションの反映時) に呼ぶ。位置の要求は同じフレームの配置に反映される。
 */
internal class KsPositionKeeper<Item> {
    private var items: List<Item>? = null
    private var plan: KsGroupPlan? = null
    private var columns: Int = 0
    private var pagingState: KsPagingState? = null
    private var showsRefreshIndicator = false

    /** 取り直しが始まってから 0 件のままで、まだ取り直しの終わりで先頭を表示していないか。 */
    private var awaitsEmptyRefreshEnd = false

    /** 末尾への挿入で、最初に配置されたときにフェードで出す項目・見出しのキー。 */
    val appearing = KsAppearingItems()

    /**
     * 末尾へ送るのを、足した分が表示範囲の高さに収まるときに限る場合の、足した最初の項目か見出しの lazy の index。
     * 限らなければ null。
     */
    private var appendedStartToFit: Int? = null

    /**
     * 表示範囲を末尾へ送る要求の延べ回数。値が変わったら、挿入を反映した後に [followEnd] を呼ぶ。
     *
     * 残件数ではなく延べ回数にするのは、続けて要求されたときも変化として観測できるようにするため。
     */
    var endFollowRequestCount: Int by mutableIntStateOf(0)
        private set

    /**
     * 配列と列数の変化を受け取り、必要なら位置を要求する。
     *
     * @param placementOf 配列での位置から、新しい配列と列数での lazy 上の置き場所を求める
     * @param safeTopPx 表示範囲の上端から、固定中の見出しを止める安全領域の境目までの長さ
     * @param pagingState ページングの状態。ページングを付けていなければ null
     * @param isPullRefreshing Pull to Refresh で始めた取り直しのインジケータを出している間か
     * @param showsRefreshIndicator この反映で Pull to Refresh のインジケータを出しているか。取り直しが終わる
     *   反映では [isPullRefreshing] は true のままで、こちらは false になる
     * @param emptyDisplayHeight 直前まで出ていた、0 件のときのページングの表示の項目の高さ
     */
    fun onUpdate(
        state: LazyGridState,
        items: List<Item>,
        key: (Item) -> Any,
        plan: KsGroupPlan,
        columns: Int,
        placementOf: (Int) -> KsItemPlacement,
        safeTopPx: Int = 0,
        pagingState: KsPagingState? = null,
        isPullRefreshing: Boolean = false,
        showsRefreshIndicator: Boolean = false,
        emptyDisplayHeight: Int = 0,
    ) {
        val previousItems = this.items
        val previousPlan = this.plan
        this.plan = plan
        val previousColumns = this.columns
        // 直前の状態は、ページングを付けているときだけ使う (途中から付けたときは無しとする)。
        val precedingPagingState = if (pagingState != null) this.pagingState else null
        this.items = items
        this.columns = columns
        val endsEmptyRefresh = endsEmptyRefresh(items, precedingPagingState, pagingState, showsRefreshIndicator)
        this.pagingState = pagingState
        this.showsRefreshIndicator = showsRefreshIndicator
        if (previousItems == null) return
        val belowHeader = previousPlan?.let { distanceBelowHeader(state, it, emptyDisplayHeight) }
        if (previousItems.isEmpty() && items.isEmpty()) {
            if (endsEmptyRefresh && state.canScrollBackward) {
                state.requestScrollToItem(0)
                return
            }
            // 0 件の表示の出し入れか入れ替え。先頭にあったフッターを保つと、変わった高さの分だけ位置がずれる。
            // 位置の要求は進行中のスクロールを止めるため、ずれうるときだけ行う。
            if (belowHeader != null) {
                val swapsAboveFooter = plan.hasEmptyDisplay &&
                    precedingPagingState != pagingState &&
                    state.firstVisibleItemIndex > previousPlan.leadingCount
                if (previousPlan.hasEmptyDisplay != plan.hasEmptyDisplay || swapsAboveFooter) {
                    state.requestScrollToItem(plan.leadingCount, belowHeader)
                }
            } else if (!state.canScrollBackward && previousPlan?.hasEmptyDisplay == false && plan.hasEmptyDisplay) {
                // 先頭を表示中に現れたときは、先頭のままにする。ヘッダーが無いと、先頭に見えていたフッターの枠
                // (宣言が無くても高さ 0 で置く) が保たれて、収まらない高さの表示の始まりが上に隠れる。
                state.requestScrollToItem(0)
            }
            return
        }
        if (previousItems !== items &&
            keepEdge(state, previousItems, items, key, plan, precedingPagingState, isPullRefreshing, belowHeader)
        ) {
            return
        }
        if (previousColumns != columns && plan.pinsHeaders) {
            keepBelowPinnedHeader(state, items, key, placementOf, safeTopPx)
        }
    }

    /**
     * 0 件のまま続いた取り直しが、この反映で終わるか。1 回の取り直しで true を返すのは 1 度だけ。
     *
     * 始まりは、Pull to Refresh のインジケータを出し始めたときと、ページングの状態が取り直し中に変わったとき。
     * インジケータを出している間に状態がもう一度取り直し中に変われば、新しい取り直しとして数える。
     * 終わりは、状態が取り直し中から抜けたときと、インジケータを出し終えたときの早いほうとする。取り直しの間に項目が 1 件でもあった一覧は対象にしない。
     *
     * [pagingState] と [showsRefreshIndicator] の控えを書き換える前に、反映のたびに呼ぶ。
     */
    private fun endsEmptyRefresh(
        items: List<Item>,
        precedingPagingState: KsPagingState?,
        pagingState: KsPagingState?,
        showsRefreshIndicator: Boolean,
    ): Boolean {
        val isRefreshing = showsRefreshIndicator || pagingState == KsPagingState.Refreshing
        val showsIndicator = !this.showsRefreshIndicator && showsRefreshIndicator
        val entersRefreshing =
            this.pagingState != KsPagingState.Refreshing && pagingState == KsPagingState.Refreshing
        if (items.isNotEmpty()) {
            awaitsEmptyRefreshEnd = false
        } else if (showsIndicator || entersRefreshing) {
            awaitsEmptyRefreshEnd = true
        }
        val leavesRefreshing = precedingPagingState == KsPagingState.Refreshing
        val hidesIndicator = this.showsRefreshIndicator && !showsRefreshIndicator
        val ends = awaitsEmptyRefreshEnd &&
            pagingState != KsPagingState.Refreshing &&
            (leavesRefreshing || hidesIndicator)
        if (ends || !isRefreshing) awaitsEmptyRefreshEnd = false
        return ends
    }

    /**
     * 端を表示中の端への挿入なら、表示範囲をその端に留める。留めたら true。
     *
     * 挿入は「新しい端の項目の ID が差し替え前の配列に無い」ことで判定する。端の項目の入れ替え
     * (移動・削除) は挿入ではないため、既定の位置の保ち方のままにする。
     *
     * ページングを付けた一覧で直前の状態が取り直し中なら、位置によらず先頭にする (core/ADR-0021)。
     *
     * @param precedingPagingState 差し替えの直前のページングの状態。ページングを付けていなければ null
     * @param isPullRefreshing Pull to Refresh で始めた取り直しの間か。その間の差し替えは先頭にする
     * @param belowHeader 0 件の一覧で、ルートのヘッダーの下端から表示範囲の先頭までの長さ ([distanceBelowHeader])
     */
    private fun keepEdge(
        state: LazyGridState,
        previousItems: List<Item>,
        items: List<Item>,
        key: (Item) -> Any,
        plan: KsGroupPlan,
        precedingPagingState: KsPagingState?,
        isPullRefreshing: Boolean,
        belowHeader: Int?,
    ): Boolean {
        if (items.isEmpty()) return false
        if (isPullRefreshing || precedingPagingState == KsPagingState.Refreshing) {
            state.requestScrollToItem(0)
            return true
        }
        if (previousItems.isEmpty()) {
            if (precedingPagingState == null) {
                // 先頭に見えていたルートのフッターが保たれると、届いた項目の末尾に着く。
                if (state.canScrollBackward) return false
                state.requestScrollToItem(0)
                return true
            }
            return keepFromEmpty(state, items, key, plan, precedingPagingState, belowHeader)
        }
        val atStart = !state.canScrollBackward
        val atEnd = !state.canScrollForward
        if (atStart && isInsertion(key(items.first()), key(previousItems.first()), previousItems, key)) {
            state.requestScrollToItem(0)
            return true
        }
        if (atEnd && isInsertion(key(items.last()), key(previousItems.last()), previousItems, key)) {
            // ページングを付けた一覧では、終端になるまでは末尾に留めない (届いたページは今の位置の下に現れる)。
            if (precedingPagingState != null && precedingPagingState != KsPagingState.EndReached) return false
            // ここでは位置を要求しない。index を変える位置の要求は配置のアニメーションを打ち切り、
            // 表示範囲が一瞬で末尾へ飛ぶため。既定の位置の保ち方 (見えている先頭の項目を保つ) のまま
            // 挿入を反映させ、次のフレームから末尾までなめらかに送る。
            val appendedKeys = appendedKeys(previousItems, items, key, plan)
            val appendedStart = plan.totalLazyCount - (if (plan.hasFooter) 1 else 0) - appendedKeys.size
            requestEndFollow(appendedKeys, startToFit = appendedStart.takeIf { atStart })
            // 並び順も変わる差し替えでは、既定の保ち方が元の先頭の項目を追って、先頭から外れる。
            if (atStart && key(items.first()) != key(previousItems.first())) state.requestScrollToItem(0)
            return true
        }
        return false
    }

    /**
     * 挿入を反映した後に [followEnd] を呼ばせる。
     *
     * @param appendedKeys 末尾に足された項目・見出しのキー
     * @param startToFit 足した分が収まるときだけ末尾へ送るなら、足した最初の項目か見出しの lazy の index
     */
    private fun requestEndFollow(appendedKeys: List<Any>, startToFit: Int?) {
        appearing.replace(appendedKeys)
        appendedStartToFit = startToFit
        endFollowRequestCount += 1
    }

    /**
     * 0 件の一覧で、ルートのヘッダーの下端から表示範囲の先頭までの長さ。ヘッダーが見えていれば null
     * (そのままで位置が保たれる)。先頭を表示しているときも null で、先頭のままにするかは呼び出し側が決める。
     *
     * @param plan 今のレイアウトに反映されている構成
     */
    private fun distanceBelowHeader(state: LazyGridState, plan: KsGroupPlan, emptyDisplayHeight: Int): Int? {
        if (plan.itemCount > 0 || !state.canScrollBackward) return null
        val firstVisible = state.firstVisibleItemIndex
        if (firstVisible < plan.leadingCount) return null
        val passesDisplay = plan.hasEmptyDisplay && firstVisible > plan.leadingCount
        return state.firstVisibleItemScrollOffset + if (passesDisplay) emptyDisplayHeight else 0
    }

    /**
     * ページングを付けた 0 件の一覧に項目が届いたときの置き方。
     *
     * 0 件でも 0 件の表示とフッターの枠を置くため、既定の位置の保ち方では、表示範囲の先頭にあった枠を
     * 保とうとして、届いた最初のページの末尾に着地する。先頭を表示していれば先頭のままにする。高いヘッダーの
     * 下までスクロールしていれば、ヘッダーに対する位置を保ち、0 件の表示があった場所から項目を見せる。
     * 直前が終端で末尾を表示していれば、末尾への挿入と同じく末尾へ送る (core/ADR-0021)。
     */
    private fun keepFromEmpty(
        state: LazyGridState,
        items: List<Item>,
        key: (Item) -> Any,
        plan: KsGroupPlan,
        precedingPagingState: KsPagingState,
        belowHeader: Int?,
    ): Boolean {
        if (!state.canScrollBackward) {
            state.requestScrollToItem(0)
            return true
        }
        // ヘッダーが表示範囲の外なら、保つ枠が無くなるか項目の後ろへ動くため、項目の先頭からの位置に直す。
        if (belowHeader != null) state.requestScrollToItem(plan.leadingCount, belowHeader)
        if (precedingPagingState == KsPagingState.EndReached && !state.canScrollForward) {
            requestEndFollow(appendedKeys(emptyList(), items, key, plan), startToFit = null)
        }
        return true
    }

    /**
     * 末尾に足された項目と、それらと一緒に現れたグループの見出しのキーを返す。
     *
     * 足された範囲は、末尾から数えて差し替え前の配列に無い項目が続く範囲とする。
     */
    private fun appendedKeys(
        previousItems: List<Item>,
        items: List<Item>,
        key: (Item) -> Any,
        plan: KsGroupPlan,
    ): List<Any> {
        val previousKeys = previousItems.mapTo(HashSet(previousItems.size)) { key(it) }
        var firstAppended = items.size
        while (firstAppended > 0 && key(items[firstAppended - 1]) !in previousKeys) {
            firstAppended -= 1
        }
        if (firstAppended == items.size) return emptyList()
        val keys = ArrayList<Any>(items.size - firstAppended)
        if (plan.hasHeaders) {
            for (group in plan.groupOfItem(firstAppended) until plan.groupCount) {
                if (plan.groupStart(group) >= firstAppended) keys += plan.headerKey(group)
            }
        }
        for (index in firstAppended until items.size) keys += key(items[index])
        return keys
    }

    /**
     * 末尾への挿入を反映した後に、表示範囲を末尾までなめらかに送る。
     *
     * 挿入を反映した測定ですでに表示範囲に配置された項目は、配置のアニメーションがフェードで出して
     * いるため、[appearing] の登録から外す。残りの項目は、送る途中で最初に配置されたときにフェードする。
     * 送る距離は、足された項目を表示範囲の端に配置させてから実測する。
     *
     * 先頭も表示していたときの挿入では、足した分が収まらなければ送らず、先頭のままにする。
     */
    suspend fun followEnd(state: LazyGridState) {
        val startToFit = appendedStartToFit
        appendedStartToFit = null
        // 挿入と同じフレームでは位置を要求せず、挿入を反映した後から送る (android/ADR-0006)。
        appearing.removeAll(state.layoutInfo.visibleItemsInfo.map { it.key })
        try {
            if (!state.canScrollForward) return
            if (overflows(state, startToFit)) return
            // 1 px 送って、表示範囲のすぐ外に足された項目を配置させる (距離を実測するため)。
            state.scrollBy(1f)
            if (overflows(state, startToFit)) {
                // 前からある項目が表示範囲をちょうど埋めていて、送るまで足した項目が見えなかった。
                state.scrollBy(-1f)
                return
            }
            val remaining = state.distanceToEnd()
            if (remaining == null) {
                // 足された項目が多く、最後の項目がまだ配置されていない。
                state.animateScrollToItem(state.layoutInfo.totalItemsCount - 1)
            } else if (remaining > 0) {
                state.animateScrollBy(remaining.toFloat(), KsEndFollowSpec)
            }
        } finally {
            appearing.clear()
        }
    }

    private fun overflows(state: LazyGridState, startToFit: Int?): Boolean {
        val plan = plan ?: return false
        return startToFit != null && state.fitsAppended(plan, columns, startToFit) == false
    }

    private fun isInsertion(newId: Any, previousId: Any, previousItems: List<Item>, key: (Item) -> Any): Boolean =
        newId != previousId && previousItems.none { key(it) == newId }

    /**
     * 固定中の見出しが上端を覆っていたなら、見出しの下に見えていた先頭の項目を、新しい列数でも
     * 見出しのすぐ下に置く。
     */
    private fun keepBelowPinnedHeader(
        state: LazyGridState,
        items: List<Item>,
        key: (Item) -> Any,
        placementOf: (Int) -> KsItemPlacement,
        safeTopPx: Int,
    ) {
        val info = state.layoutInfo
        val visible = info.visibleItemsInfo
        // 安全領域に重なって置かれたときは、見出しは安全領域の境目で止まり、覆う範囲もその分だけ下へ延びる。
        val coveredEnd = info.ksPinnedHeaderCoverageEnd(safeTopPx) ?: return
        val leading = visible
            .filter { it.contentType != KsGroupHeaderContentType }
            .sortedBy { it.index }
            .firstOrNull { it.offset.y + it.size.height > coveredEnd }
            ?: return
        val leadingKey = leading.key
        val itemIndex = items.indexOfFirst { key(it) == leadingKey }
        if (itemIndex < 0) return
        val placement = placementOf(itemIndex)
        // content の上端を見出しの下端 (上側の余白の内側より上なら余白の内側) に置く。
        val headerHeight = coveredEnd - info.viewportStartOffset
        val offset = placement.leadingInsetPx - (headerHeight - info.beforeContentPadding).coerceAtLeast(0)
        state.requestScrollToItem(placement.lazyIndex, offset)
    }
}

/** 末尾への挿入で表示範囲を末尾へ送る動きの速さ。配置のアニメーションの既定と同じばね。 */
private val KsEndFollowSpec = spring<Float>(stiffness = Spring.StiffnessMediumLow)

/**
 * 末尾に足した分の縦の長さが、表示範囲の高さに収まるか。足した項目も見出しも配置されていなければ null。
 *
 * 前からある最後の行の下端から、足した最後の行の下端までを数える。表示範囲の外の行は測られていないため、
 * 配置された行の平均の高さで数える。項目の行と見出しは高さが違うことが多いため、別に数える。
 *
 * @param plan 今の構成
 * @param columns 列数
 * @param firstIndex 末尾に足した最初の項目か見出しの lazy の index
 */
private fun LazyGridState.fitsAppended(plan: KsGroupPlan, columns: Int, firstIndex: Int): Boolean? {
    val rows = plan.rows(columns)
    val endIndex = plan.totalLazyCount - (if (plan.hasFooter) 1 else 0)
    val (appended, previous) = layoutInfo.visibleItemsInfo.filter { it.index < endIndex }.partition { it.index >= firstIndex }
    if (appended.isEmpty()) return null
    val top = previous.maxOfOrNull { it.offset.y + it.size.height } ?: appended.minOf { it.offset.y }
    val bottom = appended.maxOf { it.offset.y + it.size.height }

    // 足した項目だけの行。グリッドで前からある最後の行の空きに入った項目は、平均に入れない。
    val firstRow = previous.maxOfOrNull { rows.rowOfLazy(it.index) + 1 } ?: rows.rowOfLazy(firstIndex)
    val appendedRows = appended.filter { rows.rowOfLazy(it.index) >= firstRow }
    // 足した行が見えなければ、前からある行の高さで数える。
    val itemRowHeight = appendedRows.averageRowHeight(rows, ofHeaders = false) ?: previous.averageRowHeight(rows, ofHeaders = false)
    val headerHeight = appendedRows.averageRowHeight(rows, ofHeaders = true) ?: previous.averageRowHeight(rows, ofHeaders = true)

    val lastIndex = appended.maxOf { it.index }
    val hiddenRowCount = rows.rowOfLazy(endIndex - 1) - rows.rowOfLazy(lastIndex)
    val lastGroup = plan.groupOfHeaderLazy(lastIndex).takeIf { it >= 0 } ?: plan.groupOfItem(plan.itemIndexOfLazy(lastIndex))
    val hiddenHeaderCount = if (plan.hasHeaders) plan.groupCount - 1 - lastGroup else 0
    val height = bottom - top +
        (hiddenRowCount - hiddenHeaderCount) * (itemRowHeight ?: 0f) + hiddenHeaderCount * (headerHeight ?: 0f)
    return height <= layoutInfo.viewportSize.height
}

/** 見出しの行か項目の行の、高さの平均。行の高さは、並んだ項目のうちいちばん高いものの高さ。行が無ければ null。 */
private fun List<LazyGridItemInfo>.averageRowHeight(rows: KsGroupRows, ofHeaders: Boolean): Float? =
    filter { (it.key is KsGroupHeaderKey) == ofHeaders && it.key !is KsRootSlotKey }
        .groupBy { rows.rowOfLazy(it.index) }
        .values
        .map { row -> row.maxOf { it.size.height } }
        .takeIf { it.isNotEmpty() }
        ?.average()
        ?.toFloat()

/**
 * コンテンツの末尾 (下側の余白を含む) を表示範囲の下端に合わせるのに必要な前方へのスクロール量。
 * 最後の lazy 項目が配置されていなければ null。
 */
private fun LazyGridState.distanceToEnd(): Int? {
    val info = layoutInfo
    val last = info.visibleItemsInfo.lastOrNull { it.index == info.totalItemsCount - 1 } ?: return null
    return last.offset.y + last.size.height + info.afterContentPadding - info.viewportEndOffset
}
