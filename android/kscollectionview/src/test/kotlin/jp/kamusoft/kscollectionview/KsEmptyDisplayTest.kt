package jp.kamusoft.kscollectionview

import android.view.View
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.referentialEqualityPolicy
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.ViewRootForTest
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.click
import androidx.compose.ui.test.swipeDown
import androidx.compose.ui.test.swipeUp
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlinx.coroutines.CompletableDeferred
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

/**
 * 項目が 0 件のときのページングの表示が、ルートのヘッダーとフッターの間に中身の一部として置かれ、
 * 切り替わりと大きさの変化に追従することを確かめる (core/ADR-0039)。
 *
 * 一覧は幅 300dp・高さ 600dp。0 件の表示の高さは、指定しなければ 60dp、フッターは 50dp。
 */
@RunWith(AndroidJUnit4::class)
@Config(sdk = [34], qualifiers = "w800dp-h800dp")
internal class KsEmptyDisplayTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    private val rowHeight = 60.dp
    private val footerHeight = 50.dp
    private val tolerance = 1.dp

    // ---- 置き場の計算 ----

    /** 置き場は、ヘッダーとフッターの有無と残りの高さで決まる (一覧の高さは 800)。 */
    @Test
    fun placementIsResolvedFromEdgesAndRemainingHeight() {
        class Case(
            val name: String,
            val header: Int?,
            val footer: Int?,
            val display: Int,
            val expectedTop: Int,
            val expectedContentHeight: Int,
            val padding: Pair<Int, Int> = 0 to 0,
            val safe: Pair<Int, Int> = 60 to 40,
        )
        val cases = listOf(
            Case("ヘッダーもフッターも無し", null, null, 60, 370, 800, safe = 0 to 0),
            Case("無し・安全領域", null, null, 60, 380, 800),
            Case("無し・余白では動かない", null, null, 60, 380, 800, padding = 200 to 0),
            Case("無し・安全領域の間にちょうど収まる", null, null, 700, 60, 800),
            Case("無し・収まらない", null, null, 900, 60, 1_000),
            Case("無し・収まらず余白が安全領域より大きい", null, null, 900, 100, 1_090, padding = 100 to 90),
            Case("低いヘッダーだけ", 100, null, 60, 400, 800),
            Case("低いヘッダーだけ・下の余白", 100, null, 60, 375, 800, padding = 0 to 90),
            Case("低いヘッダーとフッター", 100, 50, 60, 395, 800),
            Case("フッターだけ", null, 50, 60, 375, 800),
            Case("安全領域より低いヘッダー", 10, 50, 60, 375, 800),
            Case("残りにちょうど収まる", 690, 50, 60, 690, 800),
            Case("残りに収まらない", 700, 50, 60, 700, 810),
            Case("残りはあるが下端の安全領域に掛かる", 710, null, 60, 710, 810),
            Case("一覧より高いヘッダー", 1_000, 50, 60, 1_000, 1_110),
            Case("中身の無い表示", 100, 50, 0, 425, 800),
        )
        for (case in cases) {
            val placement = KsEmptyDisplayPlacement(
                containerHeight = 800,
                paddingTop = case.padding.first,
                paddingBottom = case.padding.second,
                safeTop = case.safe.first,
                safeBottom = case.safe.second,
                hasHeader = case.header != null,
                hasFooter = case.footer != null,
            )
            val header = case.header ?: 0
            val footer = case.footer ?: 0
            val item = placement.itemHeight(case.display)
            val natural = case.padding.first + header + item + footer + case.padding.second
            // 全体が収まるときだけ、行の並べ方で場所を決める。
            val itemTop = if (natural < 800) placement.itemTop(header, item, footer) else header
            val top = case.padding.first + itemTop + placement.displayOffsetInItem(case.display)
            assertEquals("表示の上端 (${case.name})", case.expectedTop, top)
            assertEquals("内容の長さ (${case.name})", case.expectedContentHeight, maxOf(natural, 800))
        }
    }

    // ---- 一覧の中の置き場 ----

    /** 3 つの表示はどれもヘッダーとフッターの間に置かれ、フッターは下端まで下がる。出す表示が無い状態では詰まる。 */
    @Test
    fun displaySitsBetweenHeaderAndFooter() {
        val screen = Screen()
        setContent(screen)
        for (header in listOf(null, 100.dp, 900.dp)) {
            for (footer in listOf(false, true)) {
                composeTestRule.runOnUiThread {
                    screen.header = header
                    screen.hasFooter = footer
                    screen.vm.state = KsPagingState.Idle
                }
                composeTestRule.waitForIdle()
                for (state in listOf(
                    KsPagingState.Idle, KsPagingState.Appending, KsPagingState.Failed,
                    KsPagingState.EndReached, KsPagingState.Refreshing, KsPagingState.Idle,
                )) {
                    composeTestRule.runOnUiThread { screen.vm.state = state }
                    composeTestRule.waitForIdle()
                    val label = "ヘッダー $header / フッター $footer / $state"
                    val top = header ?: 0.dp
                    val isTall = top > 600.dp
                    if (state == KsPagingState.Idle) {
                        assertEquals(label, 0, composeTestRule.countNodesWithTag("display"))
                        if (footer && !isTall) assertNear(top, composeTestRule.topOfTag("footer"), label)
                        continue
                    }
                    if (isTall) {
                        // 画面の外にあるので、末尾まで送って確かめる。
                        swipeToEnd()
                        assertNear(composeTestRule.bottomOfTag("header"), composeTestRule.topOfTag("display"), label)
                        val end = if (footer) composeTestRule.bottomOfTag("footer") else composeTestRule.bottomOfTag("display")
                        assertNear(600.dp, end, "$label: 末尾まで見える")
                        if (footer) {
                            assertNear(composeTestRule.bottomOfTag("display"), composeTestRule.topOfTag("footer"), label)
                        }
                    } else {
                        val bottom = if (footer) 600.dp - footerHeight else 600.dp
                        assertNear((top + bottom) / 2, center("display"), label)
                        if (footer) assertNear(600.dp, composeTestRule.bottomOfTag("footer"), label)
                        swipeToEnd()
                        assertNear((top + bottom) / 2, center("display"), "$label: スクロールしない")
                    }
                }
            }
        }
    }

    /** 失敗と空を差し替えていない一覧では場所を取らず、フッターはヘッダーの直後に来る。中身の無い差し替えは場所を取る。 */
    @Test
    fun onlyDeclaredDisplaysTakeSpace() {
        val screen = Screen(header = 100.dp, hasFooter = true, substitutes = false)
        setContent(screen)
        for (state in listOf(KsPagingState.Idle, KsPagingState.Failed, KsPagingState.EndReached)) {
            composeTestRule.runOnUiThread { screen.vm.state = state }
            composeTestRule.waitForIdle()
            assertNear(100.dp, composeTestRule.topOfTag("footer"), "$state")
        }
        composeTestRule.runOnUiThread {
            screen.substitutes = true
            screen.display = {}
        }
        composeTestRule.waitForIdle()
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "中身の無い差し替え")
    }

    /** ヘッダーもフッターも無い一覧では余白で動かず、横も余白で狭めない。片方だけのときは反対側の余白を除く。 */
    @Test
    fun paddingMovesDisplayOnlyWithHeaderOrFooter() {
        val screen = Screen(state = KsPagingState.EndReached)
        setContent(screen)
        for (padding in listOf(
            PaddingValues(0.dp),
            PaddingValues(start = 40.dp, top = 120.dp, end = 8.dp),
            PaddingValues(bottom = 200.dp),
        )) {
            composeTestRule.runOnUiThread { screen.padding = padding }
            composeTestRule.waitForIdle()
            val bounds = composeTestRule.onNodeWithTag("display").getUnclippedBoundsInRoot()
            assertNear(300.dp, center("display"), "$padding")
            assertNear(0.dp, bounds.left, "$padding: 左端")
            assertNear(300.dp, bounds.right, "$padding: 右端")
        }
        composeTestRule.runOnUiThread {
            screen.header = 100.dp
            screen.padding = PaddingValues(top = 20.dp, bottom = 80.dp)
        }
        composeTestRule.waitForIdle()
        assertNear((120.dp + 520.dp) / 2, center("display"), "ヘッダーだけ")
        composeTestRule.runOnUiThread { screen.hasFooter = true }
        composeTestRule.waitForIdle()
        assertNear((120.dp + 470.dp) / 2, center("display"), "ヘッダーとフッター")
        assertNear(520.dp, composeTestRule.bottomOfTag("footer"), "フッターは下の余白の上")
    }

    /** 安全領域に重なる一覧では、安全領域に掛かる分を除いた範囲の真ん中に置き、収まらない表示も隠れない。 */
    @Test
    fun displayAvoidsVerticalSafeArea() {
        val screen = Screen(state = KsPagingState.EndReached, height = 800.dp)
        setContent(screen)
        applySystemBarInsets(top = 24.dp, bottom = 48.dp)
        assertNear((24.dp + 752.dp) / 2, center("display"), "無し")
        composeTestRule.runOnUiThread { screen.header = 100.dp }
        composeTestRule.waitForIdle()
        assertNear((100.dp + 752.dp) / 2, center("display"), "ヘッダーだけ")
        composeTestRule.runOnUiThread {
            screen.header = null
            screen.hasFooter = true
        }
        composeTestRule.waitForIdle()
        assertNear((24.dp + 750.dp) / 2, center("display"), "フッターだけ")

        composeTestRule.runOnUiThread {
            screen.hasFooter = false
            screen.displayHeight = 1_000.dp
        }
        composeTestRule.waitForIdle()
        assertNear(24.dp, composeTestRule.topOfTag("display"), "収まらない表示の始まり")
        swipeToEnd()
        assertNear(752.dp, composeTestRule.bottomOfTag("display"), "収まらない表示の終わり")
    }

    /**
     * 残りの場所いっぱいに広がる表示 (`fillMaxSize`)・縦にスクロールする表示・大きさを後から決める表示も、
     * ヘッダーとフッターの間に収まる。自然な高さが分かる中身は、残りより高ければ切れずに一覧ごとスクロールする。
     * 大きさを後から決める表示は、残りがわずかなときだけ見えている範囲の高さで測る。
     */
    @Test
    fun fillingAndScrollableDisplaysFitRemainingSpace() {
        val filling: @Composable () -> Unit = {
            Box(Modifier.fillMaxSize().testTag("display"), contentAlignment = Alignment.Center) {
                Box(Modifier.fillMaxWidth().height(20.dp).testTag("message"))
            }
        }
        // フッターの高さが分からない最初の表示から、フッターが下端に見える。
        val screen = Screen(state = KsPagingState.Failed, header = 100.dp, hasFooter = true, display = filling)
        setContent(screen)
        assertNear(100.dp, composeTestRule.topOfTag("display"), "広がる表示の上端")
        assertNear(550.dp, composeTestRule.bottomOfTag("display"), "広がる表示の下端")
        assertNear(325.dp, center("message"), "広がる表示の中身")
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "フッター")
        composeTestRule.runOnUiThread { screen.header = 300.dp }
        settleHeights()
        assertNear(425.dp, center("message"), "ヘッダーが伸びた後")
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "ヘッダーが伸びた後のフッター")

        composeTestRule.runOnUiThread {
            screen.display = {
                Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
                    Box(Modifier.fillMaxWidth().height(400.dp).testTag("display"))
                }
            }
        }
        composeTestRule.waitForIdle()
        assertNear(300.dp, composeTestRule.topOfTag("display"), "スクロールする表示")
        swipeToEnd()
        assertNear(composeTestRule.topOfTag("footer"), composeTestRule.bottomOfTag("display"), "切れない")

        composeTestRule.runOnUiThread {
            screen.header = 100.dp
            screen.display = {
                BoxWithConstraints { Box(Modifier.fillMaxWidth().height(60.dp).testTag("display")) }
            }
        }
        settleHeights()
        assertNear(325.dp, center("display"), "大きさを後から決める表示")
        composeTestRule.runOnUiThread {
            screen.display = { BoxWithConstraints(Modifier.fillMaxSize()) { filling() } }
        }
        composeTestRule.waitForIdle()
        assertNear(550.dp, composeTestRule.bottomOfTag("footer") - footerHeight, "大きさを後から決めて広がる表示")
        assertNear(325.dp, center("message"), "大きさを後から決めて広がる表示の中身")
        composeTestRule.runOnUiThread { screen.header = 400.dp }
        settleHeights()
        swipeToEnd()
        assertNear(600.dp - footerHeight, composeTestRule.bottomOfTag("display"), "残りがわずかなとき")
        assertNear(-footerHeight, composeTestRule.topOfTag("display"), "残りがわずかなとき")
    }

    // ---- 大きさの変化 ----

    /** ヘッダーと表示の高さ・一覧の大きさが変わると、新しい置き場に落ち着く。 */
    @Test
    fun followsSizeChanges() {
        val screen = Screen(state = KsPagingState.Failed, header = 100.dp, hasFooter = true)
        setContent(screen)
        for (header in listOf(300.dp, 520.dp, 100.dp)) {
            composeTestRule.runOnUiThread { screen.header = header }
            settleHeights()
            val fits = header <= 490.dp
            assertNear(if (fits) (header + 550.dp) / 2 else header + 30.dp, center("display"), "ヘッダー $header")
            assertNear(if (fits) 550.dp else header + 60.dp, composeTestRule.topOfTag("footer"), "ヘッダー $header")
        }
        // ヘッダーの内側の状態だけで変える。
        for (extra in listOf(200.dp, 0.dp)) {
            composeTestRule.runOnUiThread { screen.headerExtra = extra }
            settleHeights()
            assertNear((100.dp + extra + 550.dp) / 2, center("display"), "ヘッダーの内側 $extra")
            assertNear(550.dp, composeTestRule.topOfTag("footer"), "ヘッダーの内側 $extra")
        }
        for (display in listOf(300.dp, 480.dp, 60.dp)) {
            composeTestRule.runOnUiThread { screen.displayHeight = display }
            composeTestRule.waitForIdle()
            val fits = display <= 450.dp
            assertNear(if (fits) 325.dp else 100.dp + display / 2, center("display"), "表示 $display")
            assertNear(if (fits) 550.dp else 100.dp + display, composeTestRule.topOfTag("footer"), "表示 $display")
        }
        for (footer in listOf(200.dp, 50.dp)) {
            composeTestRule.runOnUiThread { screen.footerHeight = footer }
            settleHeights()
            assertNear((100.dp + 600.dp - footer) / 2, center("display"), "フッター $footer")
            assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "フッター $footer")
        }
        composeTestRule.runOnUiThread {
            screen.width = 600.dp
            screen.height = 300.dp
        }
        settleHeights()
        assertNear((100.dp + 250.dp) / 2, center("display"), "回転")
        assertNear(300.dp, composeTestRule.bottomOfTag("footer"), "回転")
    }

    /** フッターの高さが変わる途中で画面の外へ出ても、戻ったときに途中の高さで止まらない。 */
    @Test
    fun footerHeightInterruptedOffscreenIsMeasuredAgain() {
        val screen = Screen(state = KsPagingState.EndReached, hasFooter = true)
        setContent(screen)
        composeTestRule.mainClock.autoAdvance = false
        composeTestRule.runOnUiThread { screen.hasFooter = false }
        repeat(3) { composeTestRule.mainClock.advanceTimeByFrame() }
        composeTestRule.runOnUiThread { screen.displayHeight = 1_000.dp }
        composeTestRule.mainClock.autoAdvance = true
        composeTestRule.waitForIdle()
        swipeToEnd()
        assertNear(600.dp, composeTestRule.bottomOfTag("display"), "表示の下に縮みかけの枠が残らない")
    }

    // ---- 切り替わり ----

    /** 0 件のまま状態だけが変わったとき、フッターは途中の位置を経ずに新しい場所へ移る。 */
    @Test
    fun stateOnlyChangePlacesFooterImmediately() {
        val screen = Screen(state = KsPagingState.Idle, header = 100.dp, hasFooter = true)
        setContent(screen)
        composeTestRule.mainClock.autoAdvance = false
        for ((state, top) in listOf(
            KsPagingState.Appending to 550.dp,
            KsPagingState.Idle to 100.dp,
            KsPagingState.Failed to 550.dp,
        )) {
            composeTestRule.runOnUiThread { screen.vm.state = state }
            val before = composeTestRule.topOfTag("footer")
            val tops = (0 until 12).map {
                composeTestRule.mainClock.advanceTimeByFrame()
                composeTestRule.topOfTag("footer")
            }
            assertTrue("$state: 途中の位置を通らない $tops", tops.all { it == before || it == top })
            assertNear(top, tops[2], "$state")
        }
        composeTestRule.mainClock.autoAdvance = true
    }

    /** 項目が届いたとき、下端にあったフッターは、ヘッダーの近くへ飛ばずに新しい場所へ動く。 */
    @Test
    fun footerMovesFromBottomWhenItemsArrive() {
        val screen = Screen(state = KsPagingState.Appending, header = 100.dp, hasFooter = true)
        setContent(screen)
        assertNear(550.dp, composeTestRule.topOfTag("footer"), "はじめ")
        composeTestRule.mainClock.autoAdvance = false
        composeTestRule.runOnUiThread {
            screen.vm.items = testItems(3)
            screen.vm.state = KsPagingState.EndReached
        }
        val positions = (0 until 60).map {
            composeTestRule.mainClock.advanceTimeByFrame()
            composeTestRule.topOfTag("footer")
        }
        composeTestRule.mainClock.autoAdvance = true
        assertNear(280.dp, composeTestRule.topOfTag("footer"), "3 行の下")
        assertTrue("動き始めで飛ばない: ${positions.take(5)}", positions[2] > 480.dp)
        assertTrue("行き過ぎない: ${positions.min()}", positions.all { it >= 279.dp })
    }

    /** 高いヘッダーの下までスクロールして再試行すると、項目は 0 件の表示のあった場所に出る。先頭にいれば先頭のまま。 */
    @Test
    fun itemsArriveWhereDisplayWas() {
        for (scrolled in listOf(false, true)) {
            for (header in listOf(100.dp, 900.dp)) {
                val label = "ヘッダー $header / スクロール $scrolled"
                val screen = Screen(state = KsPagingState.Failed, header = header, hasFooter = true)
                setContent(screen)
                if (scrolled) swipeToEnd()
                val headerBottom = if (header < 600.dp || scrolled) composeTestRule.bottomOfTag("header") else null
                composeTestRule.runOnUiThread { screen.vm.state = KsPagingState.Appending }
                composeTestRule.waitForIdle()
                composeTestRule.runOnUiThread {
                    screen.vm.items = testItems(50)
                    screen.vm.state = KsPagingState.Idle
                }
                composeTestRule.waitForIdle()
                assertEquals(label, 0, composeTestRule.countNodesWithTag("display"))
                if (headerBottom == null) {
                    assertNear(0.dp, composeTestRule.topOfTag("header"), label)
                } else {
                    assertNear(headerBottom, composeTestRule.bottomOfTag("header"), "$label: 位置が動かない")
                    assertNear(headerBottom, composeTestRule.topOfTag("item-0"), "$label: 最初の項目")
                }
                clearContent()
            }
        }
    }

    /** 表示とフッターだけで画面が埋まり、ヘッダーが見えていないときに届いた項目も、最初の項目から見える。 */
    @Test
    fun itemsArriveFromFirstWhenHeaderIsOffscreen() {
        val screen = Screen(state = KsPagingState.Failed, header = 300.dp, hasFooter = true, displayHeight = 700.dp)
        setContent(screen)
        swipeToEnd()
        assertEquals("ヘッダーは画面の外 (前提)", true, composeTestRule.topOfTag("display") < 0.dp)
        val displayTop = composeTestRule.topOfTag("display")
        composeTestRule.runOnUiThread {
            screen.vm.items = testItems(50)
            screen.vm.state = KsPagingState.Idle
        }
        composeTestRule.waitForIdle()
        // 表示の上端のあった位置から項目が並ぶ (150dp 上へ隠れていたので、3 行目が見え始める)。
        val firstVisible = (-displayTop.value / rowHeight.value).toInt()
        assertNear(displayTop + rowHeight * firstVisible, composeTestRule.topOfTag("item-$firstVisible"), "項目の位置")
    }

    /** 先頭を表示している一覧に、収まらない高さの 0 件の表示が現れても、先頭から見える。続けて項目が届いても先頭のまま。 */
    @Test
    fun tallDisplayAppearsFromTop() {
        for (header in listOf(null, 100.dp)) {
            for (footer in listOf(false, true)) {
                val label = "ヘッダー $header / フッター $footer"
                val screen = Screen(state = KsPagingState.Idle, header = header, hasFooter = footer, displayHeight = 800.dp)
                setContent(screen)
                composeTestRule.runOnUiThread { screen.vm.state = KsPagingState.Appending }
                composeTestRule.waitForIdle()
                val top = header ?: 0.dp
                assertNear(top, composeTestRule.topOfTag("display"), label)
                composeTestRule.runOnUiThread {
                    screen.vm.items = testItems(50)
                    screen.vm.state = KsPagingState.Idle
                }
                composeTestRule.waitForIdle()
                assertNear(top, composeTestRule.topOfTag("item-0"), "$label: 項目の到着")
                clearContent()
            }
        }
    }

    /** 先頭に見えているのが高いフッターでも、0 件の表示の出し入れと項目の到着で、中身の中の位置が変わらない。 */
    @Test
    fun positionIsKeptWhenFooterIsFirstVisible() {
        val screen = Screen(state = KsPagingState.Appending, header = 100.dp, hasFooter = true)
        screen.footerHeight = 2_000.dp
        setContent(screen)
        repeat(2) {
            composeTestRule.onNodeWithTag("list").performTouchInput {
                swipeUp(startY = bottom - 10f, endY = bottom - 210f, durationMillis = 1_000)
            }
            composeTestRule.waitForIdle()
        }
        // フッターの上端の上にある高さは、ヘッダー 100 と、出ていれば表示 60。
        val offset = 160.dp - composeTestRule.topOfTag("footer")
        assertTrue("フッターが先頭に見えている (前提): $offset", offset > 200.dp && offset < 800.dp)
        for ((state, above) in listOf(
            KsPagingState.Idle to 100.dp,
            KsPagingState.Appending to 160.dp,
            KsPagingState.Idle to 100.dp,
            KsPagingState.Failed to 160.dp,
        )) {
            composeTestRule.runOnUiThread { screen.vm.state = state }
            composeTestRule.waitForIdle()
            assertNear(above - offset, composeTestRule.topOfTag("footer"), "$state")
        }
        // 高さの違う表示へ直に入れ替わる (失敗 60 → 読み込み中 120 → 失敗 60)。
        for ((state, display) in listOf(KsPagingState.Appending to 120.dp, KsPagingState.Failed to 60.dp)) {
            composeTestRule.runOnUiThread {
                screen.displayHeight = display
                screen.vm.state = state
            }
            composeTestRule.waitForIdle()
            assertNear(100.dp + display - offset, composeTestRule.topOfTag("footer"), "$state・高さ $display")
        }
        composeTestRule.runOnUiThread {
            screen.vm.items = testItems(50)
            screen.vm.state = KsPagingState.Idle
        }
        composeTestRule.waitForIdle()
        val index = 6
        assertNear(100.dp + rowHeight * index - offset, composeTestRule.topOfTag("item-$index"), "項目の到着")
    }

    /** 高いヘッダーの末尾で終端の空を見ているときに届いた項目は、末尾まで見える (末尾への挿入の規則のまま)。 */
    @Test
    fun itemAfterEndReachedAtEndStaysAtEnd() {
        val screen = Screen(state = KsPagingState.EndReached, header = 900.dp, hasFooter = true)
        setContent(screen)
        swipeToEnd()
        composeTestRule.runOnUiThread { screen.vm.items = testItems(3) }
        composeTestRule.awaitCondition("末尾まで見える", observed = { composeTestRule.countNodesWithTag("footer") }) {
            composeTestRule.countNodesWithTag("footer") == 1
        }
        composeTestRule.waitForIdle()
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "フッターが末尾")
        assertNear(composeTestRule.bottomOfTag("item-2"), composeTestRule.topOfTag("footer"), "項目の下のフッター")
    }

    /** 項目が無くなると、表示とフッターが末尾に収まった位置で見える。 */
    @Test
    fun displayIsVisibleAfterItemsAreRemoved() {
        for (header in listOf(100.dp, 900.dp)) {
            val screen = Screen(items = testItems(50), header = header, hasFooter = true)
            setContent(screen)
            repeat(3) { swipeUpOnce() }
            composeTestRule.runOnUiThread {
                screen.vm.items = emptyList()
                screen.vm.state = KsPagingState.EndReached
            }
            composeTestRule.waitForIdle()
            val label = "ヘッダー $header"
            assertNear(600.dp, composeTestRule.bottomOfTag("footer"), label)
            if (header < 600.dp) {
                assertNear(0.dp, composeTestRule.topOfTag("header"), label)
                assertNear((header + 550.dp) / 2, center("display"), label)
            } else {
                assertNear(composeTestRule.topOfTag("footer"), composeTestRule.bottomOfTag("display"), label)
            }
            clearContent()
        }
    }

    /** ヘッダーの途中を見ている間に項目が無くなっても、新しい末尾を越えなければ位置は動かない。 */
    @Test
    fun removingItemsKeepsPositionWithinHeader() {
        val screen = Screen(items = testItems(50), header = 900.dp, hasFooter = true)
        setContent(screen)
        composeTestRule.onNodeWithTag("list").performTouchInput {
            swipeUp(startY = centerY, endY = centerY - 200f, durationMillis = 1_000)
        }
        composeTestRule.waitForIdle()
        val top = composeTestRule.topOfTag("header")
        assertTrue("ヘッダーの途中 (前提): $top", top < (-50).dp && top > (-400).dp)
        composeTestRule.runOnUiThread {
            screen.vm.items = emptyList()
            screen.vm.state = KsPagingState.EndReached
        }
        composeTestRule.waitForIdle()
        assertNear(top, composeTestRule.topOfTag("header"), "位置が動かない")
    }

    // ---- 0 件のままの取り直し ----

    /**
     * 高いヘッダーの下まで送っている間に、取り直しが 0 件のまま終わると、始め方・終わり方・空の配列を
     * 作り直したかによらず先頭を表示する。取り直しが終わるまでは、送った位置のまま動かない。
     */
    @Test
    fun refreshEndingEmptyShowsTop() {
        for (start in RefreshStart.entries) {
            for (result in listOf(KsPagingState.EndReached, KsPagingState.Failed)) {
                for (renewsArray in listOf(false, true)) {
                    val label = "$start / $result / 配列の作り直し $renewsArray"
                    val screen = Screen(
                        state = KsPagingState.EndReached,
                        header = 900.dp,
                        hasFooter = true,
                        refreshable = start != RefreshStart.App,
                        hasPaging = start != RefreshStart.PullWithoutPaging,
                    )
                    // 高いフッターでは、ヘッダーが見えている範囲の外に出る。
                    if (result == KsPagingState.Failed) screen.footerHeight = 700.dp
                    val gate = beginRefresh(screen, start, label)
                    swipeToEnd()
                    assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "取り直しの間 ($label)")

                    composeTestRule.runOnUiThread {
                        if (renewsArray) screen.emptyItems = ArrayList()
                        screen.vm.state = result
                        gate.complete(Unit)
                    }
                    composeTestRule.waitForIdle()
                    assertEquals("ヘッダーが見える ($label)", 1, composeTestRule.countNodesWithTag("header"))
                    assertNear(0.dp, composeTestRule.topOfTag("header"), "取り直しの後 ($label)")
                    clearContent()
                }
            }
        }
    }

    /** 0 件のままの取り直しで先頭にするのは終わりのたびに 1 回だけで、途中の描き直しと、終わった後の変化では動かない。 */
    @Test
    fun emptyRefreshShowsTopOnlyOnceAtItsEnd() {
        val screen = Screen(state = KsPagingState.EndReached, header = 900.dp, hasFooter = true, refreshable = true)
        val gate = beginRefresh(screen, RefreshStart.PullWithState, "はじめ")
        swipeToEnd()
        composeTestRule.runOnUiThread { screen.emptyItems = ArrayList() }
        composeTestRule.waitForIdle()
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "取り直し中のまま空の配列が届いた")

        // 状態が取り直し中から抜けた回に先頭を表示する。処理はまだ終わっていない。
        composeTestRule.runOnUiThread { screen.vm.state = KsPagingState.Failed }
        composeTestRule.waitForIdle()
        assertNear(0.dp, composeTestRule.topOfTag("header"), "取り直し中から抜けた")

        // 処理が続く間にもう一度取り直し中にすると、その終わりでも先頭を表示する。
        composeTestRule.runOnUiThread { screen.vm.state = KsPagingState.Refreshing }
        composeTestRule.waitForIdle()
        swipeToEnd()
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "2 度目の取り直しの間")
        composeTestRule.runOnUiThread { screen.vm.state = KsPagingState.Failed }
        composeTestRule.waitForIdle()
        assertNear(0.dp, composeTestRule.topOfTag("header"), "2 度目の取り直し中から抜けた")

        swipeToEnd()
        composeTestRule.runOnUiThread { gate.complete(Unit) }
        composeTestRule.waitForIdle()
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "取り直しの処理が後から終わった")

        for (state in listOf(KsPagingState.Appending, KsPagingState.Failed, KsPagingState.EndReached)) {
            composeTestRule.runOnUiThread { screen.vm.state = state }
            composeTestRule.waitForIdle()
            assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "取り直しでない変化 ($state)")
        }
    }

    /** 項目があった一覧が取り直しの途中で 0 件になったときは、取り直しが終わっても末尾に収まった位置のまま。 */
    @Test
    fun itemsRemovedDuringRefreshKeepsPositionAtItsEnd() {
        val screen = Screen(
            items = testItems(50), state = KsPagingState.EndReached, header = 900.dp, hasFooter = true,
        )
        beginRefresh(screen, RefreshStart.App, "項目あり")
        repeat(3) { swipeUpOnce() }
        composeTestRule.runOnUiThread { screen.vm.items = emptyList() }
        composeTestRule.waitForIdle()
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "取り直し中に 0 件になった")
        composeTestRule.runOnUiThread { screen.vm.state = KsPagingState.EndReached }
        composeTestRule.waitForIdle()
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "取り直しが終わった")
    }

    // ---- 操作 ----

    /** 見えている範囲の真ん中まで届くヘッダーの中の操作と、0 件の表示の再試行がどちらも行える。 */
    @Test
    fun headerAndRetryAreBothTappable() {
        val screen = Screen(state = KsPagingState.Failed, header = 450.dp)
        setContent(screen)
        composeTestRule.onRoot().performTouchInput { click(androidx.compose.ui.geometry.Offset(150.dp.toPx(), 300.dp.toPx())) }
        composeTestRule.waitForIdle()
        assertEquals("ヘッダーの真ん中寄りを押せる", 1, screen.headerTaps)
        composeTestRule.onNodeWithTag("display").performTouchInput { click() }
        composeTestRule.awaitCondition("再試行", observed = { screen.vm.loadMoreCount }) { screen.vm.loadMoreCount == 1 }
        assertEquals("ヘッダーは表示のタップを受けない", 1, screen.headerTaps)
    }

    /** 0 件の表示を出していても引っ張って取り直せ、その間も終わった後も表示は置き場にある。 */
    @Test
    fun pullToRefreshKeepsDisplayInPlace() {
        val screen = Screen(state = KsPagingState.EndReached, header = 100.dp, hasFooter = true, refreshable = true)
        val gate = CompletableDeferred<Unit>()
        screen.vm.refreshGate = gate
        setContent(screen)
        composeTestRule.onNode(hasScrollAction()).performTouchInput {
            swipeDown(startY = centerY, endY = bottom - 10f, durationMillis = 300)
        }
        composeTestRule.awaitCondition("取り直しの開始", observed = { screen.vm.refreshCount }) { screen.vm.refreshCount == 1 }
        assertNear(325.dp, center("display"), "取り直しの間")
        gate.complete(Unit)
        composeTestRule.waitForIdle()
        assertNear(325.dp, center("display"), "取り直しの後")
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "取り直しの後のフッター")
    }

    /** スクロールの命令は、先頭ならヘッダーの上端、末尾ならフッターの下端まで送る。 */
    @Test
    fun scrollCommandsReachBothEnds() {
        val screen = Screen(state = KsPagingState.Failed, header = 900.dp, hasFooter = true)
        setContent(screen)
        composeTestRule.runOnUiThread { screen.controller.scrollToEnd(animated = false) }
        composeTestRule.awaitCondition("末尾") { composeTestRule.countNodesWithTag("footer") == 1 }
        assertNear(600.dp, composeTestRule.bottomOfTag("footer"), "末尾")
        composeTestRule.runOnUiThread { screen.controller.scrollToStart(animated = false) }
        composeTestRule.awaitCondition("先頭") { composeTestRule.countNodesWithTag("header") == 1 }
        composeTestRule.waitForIdle()
        assertNear(0.dp, composeTestRule.topOfTag("header"), "先頭")
    }

    // ---- 補助 ----

    /** 画面の値。試験の側から書き換える。 */
    private inner class Screen(
        items: List<TestItem> = emptyList(),
        state: KsPagingState = KsPagingState.Idle,
        header: Dp? = null,
        hasFooter: Boolean = false,
        displayHeight: Dp = 60.dp,
        height: Dp = 600.dp,
        display: (@Composable () -> Unit)? = null,
        substitutes: Boolean = true,
        val refreshable: Boolean = false,
        val hasPaging: Boolean = true,
    ) {
        val vm = KsPagingProbeVm(items, state)
        val controller = KsScrollController()

        /** 項目が 0 件のときに渡す配列。中身が同じ空でも、作り直したら新しい配列として一覧へ届く。 */
        var emptyItems: List<TestItem> by mutableStateOf(emptyList(), referentialEqualityPolicy())
        var header: Dp? by mutableStateOf(header)
        var hasFooter by mutableStateOf(hasFooter)
        var footerHeight by mutableStateOf(this@KsEmptyDisplayTest.footerHeight)
        var displayHeight by mutableStateOf(displayHeight)
        var padding by mutableStateOf(PaddingValues(0.dp))
        var width by mutableStateOf(300.dp)
        var height by mutableStateOf(height)
        var display: (@Composable () -> Unit)? by mutableStateOf(display)
        var substitutes by mutableStateOf(substitutes)
        var headerExtra by mutableStateOf(0.dp)
        var headerTaps = 0
    }

    /** 取り直しの始め方。 */
    private enum class RefreshStart {
        /** 引っ張らずに状態を取り直し中にする。 */
        App,

        /** 引っ張り、処理の中で状態を取り直し中にする。 */
        PullWithState,

        /** 引っ張り、処理は状態を取り直し中にしてすぐ戻る。 */
        PullReturningEarly,

        /** 引っ張り、状態は取り直し中にしない。 */
        PullWithoutState,

        /** ページングの無い一覧で引っ張る。 */
        PullWithoutPaging,
    }

    /** [screen] を出して取り直しを始める。返した門を開けると、引っ張って始めた取り直しの処理が終わる。 */
    private fun beginRefresh(screen: Screen, start: RefreshStart, label: String): CompletableDeferred<Unit> {
        val gate = CompletableDeferred<Unit>()
        if (start == RefreshStart.PullWithState || start == RefreshStart.PullReturningEarly) {
            screen.vm.onRefresh = { state = KsPagingState.Refreshing }
        }
        if (start != RefreshStart.PullReturningEarly) screen.vm.refreshGate = gate
        setContent(screen)
        if (start == RefreshStart.App) {
            composeTestRule.runOnUiThread { screen.vm.state = KsPagingState.Refreshing }
            composeTestRule.waitForIdle()
        } else {
            composeTestRule.onNode(hasScrollAction()).performTouchInput {
                swipeDown(startY = top + 10f, endY = bottom - 10f, durationMillis = 300)
            }
            composeTestRule.awaitCondition("取り直しの開始 ($label)", observed = { screen.vm.refreshCount }) {
                screen.vm.refreshCount == 1
            }
        }
        return gate
    }

    private var current: Screen? by mutableStateOf(null)
    private var hasContent = false

    private fun setContent(screen: Screen) {
        composeTestRule.runOnUiThread { current = screen }
        if (!hasContent) {
            hasContent = true
            composeTestRule.setContent { current?.let { Content(it) } }
        }
        composeTestRule.waitForIdle()
    }

    private fun clearContent() {
        composeTestRule.runOnUiThread { current = null }
        composeTestRule.waitForIdle()
    }

    @Composable
    private fun Content(screen: Screen) {
        val vm = screen.vm
        val header = screen.header
        TestContainer(screen.width, screen.height) {
            KsCollectionView(
                items = vm.items.ifEmpty { screen.emptyItems },
                key = { it.id },
                modifier = Modifier.testTag("list"),
                contentPadding = screen.padding,
                listSeparators = false,
                scrollController = screen.controller,
                header = if (header != null) {
                    {
                        Box(
                            Modifier.fillMaxWidth().height(header + screen.headerExtra).clickable { screen.headerTaps += 1 }
                                .testTag("header"),
                        )
                    }
                } else {
                    null
                },
                footer = if (screen.hasFooter) {
                    { Box(Modifier.fillMaxWidth().height(screen.footerHeight).testTag("footer")) }
                } else {
                    null
                },
                paging = if (screen.hasPaging) paging(screen) else null,
                onRefresh = if (screen.refreshable) vm.refresh else null,
            ) { template { item -> Box(Modifier.fillMaxWidth().height(rowHeight).testTag(item.id)) } }
        }
    }

    private fun paging(screen: Screen) = KsPaging(
        state = screen.vm.state,
        onLoadMore = screen.vm.loadMore,
        loadingPlaceholder = { Display(screen) },
        failedPlaceholder = if (screen.substitutes) {
            { retry -> Display(screen, Modifier.clickable(onClick = retry)) }
        } else {
            null
        },
        emptyPlaceholder = if (screen.substitutes) ({ Display(screen) }) else null,
    )

    @Composable
    private fun Display(screen: Screen, modifier: Modifier = Modifier) {
        screen.display?.invoke()
            ?: Box(modifier.fillMaxWidth().height(screen.displayHeight).testTag("display"))
    }

    private fun swipeUpOnce() {
        composeTestRule.onNodeWithTag("list").performTouchInput {
            swipeUp(startY = bottom - 10f, endY = top + 10f, durationMillis = 300)
        }
        composeTestRule.waitForIdle()
    }

    private fun swipeToEnd() = repeat(2) { swipeUpOnce() }

    /** 高さの変化のアニメーションが終わるまで待つ。 */
    private fun settleHeights() = composeTestRule.waitForIdle()

    private fun center(tag: String): Dp {
        val bounds = composeTestRule.onNodeWithTag(tag).getUnclippedBoundsInRoot()
        return (bounds.top + bounds.bottom) / 2
    }

    private fun applySystemBarInsets(top: Dp, bottom: Dp) {
        val view: View = (composeTestRule.onRoot().fetchSemanticsNode().root as ViewRootForTest).view
        val topPx = with(composeTestRule.density) { top.roundToPx() }
        val bottomPx = with(composeTestRule.density) { bottom.roundToPx() }
        composeTestRule.runOnUiThread {
            val insets = android.view.WindowInsets.Builder()
                .setInsets(android.view.WindowInsets.Type.statusBars(), android.graphics.Insets.of(0, topPx, 0, 0))
                .setInsets(android.view.WindowInsets.Type.navigationBars(), android.graphics.Insets.of(0, 0, 0, bottomPx))
                .build()
            view.dispatchApplyWindowInsets(insets)
        }
        composeTestRule.waitForIdle()
    }

    private fun assertNear(expected: Dp, actual: Dp, message: String) {
        assertTrue(
            "$message (期待 $expected / 実測 $actual)",
            kotlin.math.abs((expected - actual).value) <= tolerance.value,
        )
    }
}
