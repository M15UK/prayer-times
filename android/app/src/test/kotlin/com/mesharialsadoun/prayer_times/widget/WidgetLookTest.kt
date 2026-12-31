package com.mesharialsadoun.prayer_times.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class WidgetLookTest {
    private val white = 0xFFFFFFFF.toInt()
    private val navy = 0xFF14203A.toInt()

    @Test
    fun readsEveryLookTheEditorSaves() {
        assertEquals(Look.Prayers, lookOf("prayers"))
        assertEquals(Look.Picture(Painting.RIYADH), lookOf("riyadh"))
        assertEquals(Look.Picture(Painting.AL_GHAT_ROAD), lookOf("alGhatRoad"))
        assertEquals(Look.Card(GLASS), lookOf("glass"))
        assertEquals(Look.Card(WHITE), lookOf("white"))
        assertEquals(Look.Clear, lookOf("clear"))
        assertEquals(Look.Card(0xFF2F62A0.toInt()), lookOf("#2F62A0"))
    }

    @Test
    fun anUnknownOrBrokenLookIsThePrayersPicture() {
        for (saved in listOf(null, "", "sparkle", "#12", "#GGGGGG")) assertEquals(Look.Prayers, lookOf(saved))
    }

    @Test
    fun wordsAreWhiteOnDarkCardsAndDarkOnLightOnes() {
        assertEquals(white, inkOn(lookOf("glass")).text)
        assertEquals(navy, inkOn(lookOf("white")).text)
        assertEquals(white, inkOn(lookOf("#102030")).text)
        assertEquals(navy, inkOn(lookOf("#F5E6C8")).text)
        assertEquals(white, inkOn(Look.Prayers).text)
    }

    @Test
    fun onEveryColourTheWordsAndTheNextPrayerCanBeRead() {
        for (red in 0..255 step 15) for (green in 0..255 step 15) for (blue in 0..255 step 15) {
            val card = (0xFF shl 24) or (red shl 16) or (green shl 8) or blue
            val ink = inkOn(Look.Card(card))
            assertTrue("words on %08X".format(card), contrast(ink.text, card) >= 4.0)
            assertTrue("next prayer on %08X".format(card), contrast(ink.next, card) >= 4.0)
        }
    }

    @Test
    fun aPaintingIsCutToCoverTheCard() {
        val cut = cut(imageWidth = 1408, imageHeight = 3040, width = 356f, height = 208f, zoom = 1f, top = 0.432f, left = 0.5f)

        assertEquals(0, cut.left)
        assertEquals(1408, cut.right)
        assertEquals(1313, cut.top)
        assertEquals(823, cut.bottom - cut.top)
    }

    @Test
    fun theCutNeverLeavesThePainting() {
        val low = cut(1408, 3040, width = 170f, height = 356f, zoom = 1f, top = 0.9f, left = 1f)
        assertEquals(3040, low.bottom)
        val high = cut(1408, 3040, width = 170f, height = 170f, zoom = 1f, top = -0.2f, left = 0f)
        assertEquals(0, high.top)
        // Taller than the whole painting: closer in, so it still covers.
        val tall = cut(1408, 3040, width = 100f, height = 400f, zoom = 1f, top = 0f, left = 0.5f)
        assertEquals(3040, tall.bottom - tall.top)
        assertEquals(760, tall.right - tall.left)
    }

    @Test
    fun aWidgetsDesignGrowsToItsSizeAndKeepsItsShape() {
        val same = fit(width = 356f, height = 84f, designWidth = 356f, designHeight = 84f)
        assertEquals(Fit(scale = 1f, width = 356f, height = 84f), same)
        // Twice as wide but no taller: the same size of words, with more room.
        assertEquals(Fit(1f, 712f, 84f), fit(712f, 84f, 356f, 84f))
        assertEquals(Fit(0.5f, 356f, 200f), fit(178f, 100f, 356f, 84f))
    }
}
