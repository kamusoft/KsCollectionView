package jp.kamusoft.kscollectionview

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpRect
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

/**
 * ルートのヘッダー / フッターとグループの見出しの、横の位置を確かめる。
 *
 * 一覧は幅 300dp。左の余白 10dp・右の余白 50dp で、中身の範囲は 10〜250dp (中央は 130dp)。
 */
@RunWith(AndroidJUnit4::class)
@Config(sdk = [34], qualifiers = "w400dp-h800dp")
internal class KsNarrowContentPlacementTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    private val start = 10.dp
    private val end = 250.dp
    private val center = 130.dp

    private data class Case(
        val paging: KsPagingState?,
        val pinned: Boolean = true,
        val direction: LayoutDirection = LayoutDirection.Ltr,
        val layout: KsLayout = KsLayout.List(),
    )

    private val cases = listOf(
        Case(paging = null),
        Case(paging = null, pinned = false),
        Case(paging = null, direction = LayoutDirection.Rtl),
        Case(paging = null, layout = KsLayout.Grid(columns = KsColumns.Fixed(2))),
        Case(paging = KsPagingState.Idle),
        Case(paging = KsPagingState.Failed, direction = LayoutDirection.Rtl),
        Case(paging = KsPagingState.EndReached, pinned = false),
    )

    /** 幅の狭い中身は、左右の余白を除いた範囲の水平中央に置く。 */
    @Test
    fun narrowContentIsCentered() {
        forEachCase({ tag, width -> Box(Modifier.size(width, 30.dp).testTag(tag)) }) { case ->
            for ((tag, width) in Widths) {
                val bounds = bounds(tag)
                assertNear(center, (bounds.left + bounds.right) / 2, "$case $tag の中央")
                assertNear(width, bounds.right - bounds.left, "$case $tag の幅")
            }
            if (case.paging == KsPagingState.Failed || case.paging == KsPagingState.EndReached) {
                val display = bounds("paging")
                assertNear(center, (display.left + display.right) / 2, "$case ページングの表示の中央")
                assertNear(display.bottom, bounds("footer").top, "$case フッターはページングの表示のすぐ下")
            }
        }
    }

    /** 幅いっぱいの中身と、与えられた幅から大きさを決める中身は、範囲の端から端までを占める。 */
    @Test
    fun wideContentFillsTheRange() {
        val contents: List<Pair<String, @Composable (String, Dp) -> Unit>> = listOf(
            "fillMaxWidth" to { tag, _ -> Box(Modifier.fillMaxWidth().height(30.dp).testTag(tag)) },
            "BoxWithConstraints" to { tag, _ ->
                BoxWithConstraints { Box(Modifier.size(maxWidth, 30.dp).testTag(tag)) }
            },
        )
        var content by mutableStateOf(contents.first())
        forEachCase({ tag, width -> content.second(tag, width) }) { case ->
            for (next in contents) {
                composeTestRule.runOnUiThread { content = next }
                composeTestRule.waitForIdle()
                for (tag in Widths.keys) {
                    val bounds = bounds(tag)
                    assertNear(start, bounds.left, "$case ${next.first} $tag の左端")
                    assertNear(end, bounds.right, "$case ${next.first} $tag の右端")
                }
            }
        }
    }

    /** 同じ画面の中で構成を差し替えながら、[check] をすべての構成で呼ぶ。 */
    private fun forEachCase(content: @Composable (tag: String, width: Dp) -> Unit, check: (Case) -> Unit) {
        var case by mutableStateOf(cases.first())
        composeTestRule.setContent {
            CompositionLocalProvider(LocalLayoutDirection provides case.direction) {
                TestContainer {
                    key(case) {
                        KsCollectionView(
                            items = testItems(4),
                            key = { it.id },
                            layout = case.layout,
                            contentPadding = PaddingValues.Absolute(left = start, right = 50.dp),
                            header = { content("header", Widths.getValue("header")) },
                            footer = { content("footer", Widths.getValue("footer")) },
                            groups = KsGroups(by = { it.id > "item-1" }, pinnedHeaders = case.pinned) { group, _ ->
                                content("group-$group", Widths.getValue("group-$group"))
                            },
                            paging = case.paging?.let { state ->
                                KsPaging(
                                    state = state,
                                    onLoadMore = {},
                                    failedFooter = { Box(Modifier.size(90.dp, 20.dp).testTag("paging")) },
                                    endReachedFooter = { Box(Modifier.size(70.dp, 20.dp).testTag("paging")) },
                                )
                            },
                        ) { template { Box(Modifier.fillMaxWidth().height(40.dp)) } }
                    }
                }
            }
        }
        for (next in cases) {
            composeTestRule.runOnUiThread { case = next }
            composeTestRule.waitForIdle()
            check(next)
        }
    }

    private fun bounds(tag: String): DpRect = composeTestRule.onNodeWithTag(tag).getUnclippedBoundsInRoot()

    private fun assertNear(expected: Dp, actual: Dp, message: String) {
        assertEquals(message, expected.value, actual.value, 0.6f)
    }

    private companion object {
        /** 中身のタグと、狭い中身の幅。 */
        val Widths = mapOf("header" to 60.dp, "group-false" to 80.dp, "group-true" to 100.dp, "footer" to 50.dp)
    }
}
