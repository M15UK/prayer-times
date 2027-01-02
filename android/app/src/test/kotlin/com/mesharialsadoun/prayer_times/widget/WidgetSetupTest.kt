package com.mesharialsadoun.prayer_times.widget

import org.junit.Assert.assertEquals
import org.junit.Test

class WidgetSetupTest {
    @Test
    fun readsWhatTheEditorSaved() {
        val setup = setupOf("""{"look": "white", "parts": ["line", "date"]}""", DrawnWidget.DAY)

        assertEquals(Look.Card(WHITE), setup.look)
        assertEquals(setOf(Part.LINE, Part.DATE), setup.parts)
    }

    @Test
    fun aWidgetWithNothingSavedStartsAsItWasDesigned() {
        for (saved in listOf(null, "", "[]", "not json")) {
            assertEquals(Setup(Look.Prayers, DrawnWidget.DAY.shown), setupOf(saved, DrawnWidget.DAY))
            assertEquals(Look.Glass(START_LEVEL), setupOf(saved, DrawnWidget.GLASS).look)
        }
    }

    @Test
    fun aLookSavedBeforePartsCouldBeChosenKeepsTheWidgetsOwnParts() {
        assertEquals(Setup(Look.Clear, DrawnWidget.DAY.shown), setupOf("""{"look": "clear"}""", DrawnWidget.DAY))
    }

    @Test
    fun partsItCanNotShowAreLeftOutAndItsTimerAlwaysStays() {
        val setup = setupOf("""{"look": "liquid20", "parts": ["date", "times", "sparkle"]}""", DrawnWidget.GLASS)

        assertEquals(setOf(Part.TIMER, Part.DATE), setup.parts)
    }

    @Test
    fun theFirstSixAndTheLockScreenKeepTheirOwnLook() {
        val white = """{"look": "white", "parts": []}"""

        assertEquals(Look.Card(TEAL), setupOf(white, DrawnWidget.MINI).look)
        assertEquals(Look.Lock, setupOf(white, DrawnWidget.LOCK_SMALL).look)
    }

    @Test
    fun theWordsAreAsLargeAsTheUserWants() {
        assertEquals(85, setupOf("""{"size": 85}""", DrawnWidget.DAY).size)
        assertEquals(85, setupOf("""{"size": 85}""", DrawnWidget.PRAYER_STRIP).size)
        assertEquals(85, setupOf("""{"size": 85}""", DrawnWidget.LOCK_SMALL).size)
    }

    @Test
    fun aSizeThatIsMissingOrImpossibleNeverBreaksTheWidget() {
        assertEquals(OWN_SIZE, setupOf("""{"look": "white"}""", DrawnWidget.DAY).size)
        assertEquals(OWN_SIZE, setupOf("""{"size": "huge"}""", DrawnWidget.DAY).size)
        assertEquals(SIZES.first, setupOf("""{"size": 0}""", DrawnWidget.DAY).size)
        assertEquals(SIZES.last, setupOf("""{"size": 900}""", DrawnWidget.DAY).size)
    }

    @Test
    fun everyWidgetHasItsOwnKeyAndProvider() {
        assertEquals(DrawnWidget.entries.size, DrawnWidget.entries.map { it.key }.toSet().size)
        assertEquals(DrawnWidget.entries.size, DrawnWidget.entries.map { it.provider }.toSet().size)
    }
}
