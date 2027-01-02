package com.mesharialsadoun.prayer_times.widget

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Uses the same payload file as the app's Dart test, so the two can't drift. */
class WidgetTimerTest {
    private val payload = parsePayload(File("../../test/unit/data/widget_payload_fixture.json").readText())!!

    private val second = 1000L
    private val minute = 60 * second
    private val asr = 1792937820000
    private val maghrib = 1792947000000
    private val isha = 1792952220000
    private val midnight = 1792972800000
    private val tomorrowsFajr = 1792991100000

    private fun timerAt(now: Long, from: Payload = payload) = timerAt(from, pick(from, now)!!.next!!, now)

    private fun shownAt(now: Long) = timerAt(now).let { it.row.name + " " + it.minutes(now) + it.seconds(now) }

    @Test
    fun aPrayerThatHasJustStartedCountsUp() {
        assertEquals("Maghrib 0:00", shownAt(maghrib))
        assertEquals("Maghrib 20:14", shownAt(maghrib + 20 * minute + 14 * second))
        assertTrue(timerAt(maghrib).since)
    }

    @Test
    fun afterHalfAnHourItCountsDownToTheNext() {
        assertEquals("Maghrib 29:59", shownAt(maghrib + 30 * minute - second))
        val turned = timerAt(maghrib + 30 * minute)

        assertFalse(turned.since)
        assertEquals("Isha", turned.row.name)
        assertEquals("Isha 56:59", shownAt(maghrib + 30 * minute))
    }

    @Test
    fun theLastMinuteOfTheCountdownRunsDownToZero() {
        assertEquals("Fajr 1:06:46", shownAt(tomorrowsFajr - 66 * minute - 47 * second))
        assertEquals("Isha 0:59", shownAt(isha - minute))
        assertEquals("Isha 0:00", shownAt(isha - 1))
    }

    @Test
    fun theSecondsFollowTheClocksOwnSoTheWheelAndThePictureAgree() {
        // Every prayer is on a whole minute: up shows the clock's second, down 59 less it.
        for (past in 0L until 60L) {
            val up = maghrib + 7 * minute + past * second
            assertEquals(past.toString().padStart(2, '0'), timerAt(up).seconds(up))
            val down = isha - 40 * minute + past * second
            assertEquals((59 - past).toString().padStart(2, '0'), timerAt(down).seconds(down))
        }
    }

    @Test
    fun sunriseIsNeverCounted() {
        val sunrise = 1792910340000

        assertEquals("Dhuhr", timerAt(sunrise + minute).row.name)
        assertFalse(timerAt(sunrise + minute).since)
    }

    @Test
    fun afterIshaItCountsToTomorrowsFajrAcrossMidnight() {
        assertEquals(tomorrowsFajr, timerAt(isha + 31 * minute).row.at)
        assertEquals(tomorrowsFajr, timerAt(midnight + minute).row.at)
    }

    @Test
    fun aPrayerJustBeforeMidnightStillCountsUpAfterIt() {
        val days = payload.days
        val late = days[0].rows.map { if (it.at == isha) it.copy(at = midnight - 10 * minute) else it }
        val summer = payload.copy(days = listOf(days[0].copy(rows = late), days[1]))

        assertTrue(timerAt(midnight + 5 * minute, summer).since)
        assertEquals("Isha", timerAt(midnight + 5 * minute, summer).row.name)
    }

    @Test
    fun aTickingWidgetWakesEachMinuteAndAMovingOneEachTenMinutes() {
        val now = asr + 12 * minute + 34 * second

        assertEquals(asr + 13 * minute, wakeAt(now, changes = maghrib, ticking = true, moving = true))
        assertEquals(0L, wakeAt(now, changes = maghrib, ticking = false, moving = true) % (10 * minute))
        assertEquals(maghrib, wakeAt(now, changes = maghrib, ticking = false, moving = false))
        // Never later than the next prayer or midnight.
        assertEquals(now + 5, wakeAt(now, changes = now + 5, ticking = true, moving = true))
    }
}
