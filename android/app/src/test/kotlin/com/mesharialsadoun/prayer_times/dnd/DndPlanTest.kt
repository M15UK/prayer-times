package com.mesharialsadoun.prayer_times.dnd

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class DndPlanTest {
    // Two windows: 1000–2000 and 5000–6000 (milliseconds, for short).
    private val windows = listOf(DndWindow(1000, 2000), DndWindow(5000, 6000))

    @Test
    fun turnsItOnAtAPrayerWhenThePhoneIsNotAlreadySilenced() {
        assertEquals(
            DndChange.TURN_ON,
            dndChange(now = 1500, windows, filter = PhoneFilter.ALL, ours = false),
        )
    }

    @Test
    fun leavesTheUsersOwnDoNotDisturbAlone() {
        assertEquals(
            DndChange.NONE,
            dndChange(now = 1500, windows, filter = PhoneFilter.PRIORITY, ours = false),
        )
        assertEquals(
            DndChange.NONE,
            dndChange(now = 3000, windows, filter = PhoneFilter.PRIORITY, ours = false),
        )
    }

    @Test
    fun turnsItOffAfterThePrayerOnlyIfTheAppTurnedItOn() {
        assertEquals(
            DndChange.TURN_OFF,
            dndChange(now = 2000, windows, filter = PhoneFilter.PRIORITY, ours = true),
        )
    }

    @Test
    fun forgetsItIfTheUserChangedItMeanwhile() {
        assertEquals(
            DndChange.FORGET,
            dndChange(now = 2000, windows, filter = PhoneFilter.ALL, ours = true),
        )
        assertEquals(
            DndChange.FORGET,
            dndChange(now = 2000, windows, filter = PhoneFilter.OTHER, ours = true),
        )
    }

    @Test
    fun doesNothingMoreWhileItsWindowLasts() {
        assertEquals(
            DndChange.NONE,
            dndChange(now = 1999, windows, filter = PhoneFilter.PRIORITY, ours = true),
        )
    }

    @Test
    fun wakesAtTheNextStartOrEnd() {
        assertEquals(1000L, nextBoundary(now = 0, windows))
        assertEquals(2000L, nextBoundary(now = 1000, windows))
        assertEquals(5000L, nextBoundary(now = 2000, windows))
        assertNull(nextBoundary(now = 6000, windows))
    }

    @Test
    fun readsTheWindowsTheAppSends() {
        assertEquals(windows, parseWindows("""[{"start":1000,"end":2000},{"start":5000,"end":6000}]"""))
    }

    @Test
    fun skipsBrokenWindowsRatherThanFail() {
        assertEquals(
            listOf(DndWindow(1000, 2000)),
            parseWindows("""[{"start":1000,"end":2000},{"start":"soon"},{"start":9,"end":3}]"""),
        )
        assertEquals(emptyList<DndWindow>(), parseWindows("not json"))
    }
}
