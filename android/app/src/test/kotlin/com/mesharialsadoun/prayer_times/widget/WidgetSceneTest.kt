package com.mesharialsadoun.prayer_times.widget

import java.io.File
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Uses the same payload file as the app's Dart test, so the two can't drift. */
class WidgetSceneTest {
    private val json = File("../../test/unit/data/widget_payload_fixture.json").readText()
    private val payload = parsePayload(json)!!

    // Moments in milliseconds since 1970 (UTC), as the payload stores them.
    private val dhuhr = 1792929000000
    private val asr = 1792937820000
    private val evening = 1792958400000 // 20:00 on 25 October 2026, after Isha
    private val beforeFajr = 1792890000000 // 01:00, as the clocks go back

    private fun sceneAt(now: Long, from: Payload = payload) = sceneOf(from, pick(from, now)!!, now, is24Hour = false)!!

    @Test
    fun namesTheNextPrayerAndMarksItInTheSix() {
        val scene = sceneAt(dhuhr)

        assertEquals("Asr", scene.next.name)
        assertEquals(ClockText("2:17", "PM"), scene.next.clock)
        assertEquals(3, scene.nextSlot)
        assertEquals(listOf("5:04", "6:39", "11:50", "2:17", "4:50", "6:17"), scene.cells.map { it!!.clock.digits })
        assertEquals(listOf(3), scene.cells.indices.filter { scene.cells[it]!!.isNext })
    }

    @Test
    fun afterIshaTheNextIsTomorrowsFajrSoNoneOfTodaysIsMarked() {
        val scene = sceneAt(evening)

        assertEquals("Fajr", scene.next.name)
        assertEquals(0, scene.nextSlot)
        assertTrue(scene.cells.none { it!!.isNext })
    }

    @Test
    fun theTimerNamesThePrayerItCounts() {
        val during = sceneAt(dhuhr + 10 * 60_000)

        assertTrue(during.timer.since)
        assertEquals("Dhuhr", during.timed.name)
        assertEquals(listOf(2), during.cells.indices.filter { during.cells[it]!!.isTimed })
        assertEquals("Asr", during.next.name)
        assertEquals("Asr", sceneAt(dhuhr + 31 * 60_000).timed.name)
    }

    @Test
    fun timesBeforeTheLastPrayerArePast() {
        assertEquals(listOf(0, 1), sceneAt(dhuhr).cells.indices.filter { sceneAt(dhuhr).cells[it]!!.isPast })
        assertTrue(sceneAt(beforeFajr).cells.none { it!!.isPast })
    }

    @Test
    fun aHiddenTimeLeavesItsPlaceEmpty() {
        val display = parsePayload(File("../../test/unit/data/widget_payload_display_fixture.json").readText())!!

        assertNull(sceneAt(dhuhr, display).cells[1])
    }

    @Test
    fun theSunStandsBetweenTheTwoTimesItIsBetween() {
        assertEquals(2.0, sceneAt(dhuhr).sun, 0.001)
        assertEquals(2.5, sceneAt((dhuhr + asr) / 2).sun, 0.001)
        assertEquals(0.0, sceneAt(beforeFajr).sun, 0.001)
        assertEquals(5.0, sceneAt(evening).sun, 0.001)
    }

    @Test
    fun theRingFillsFromTheLastPrayerToTheNext() {
        assertEquals(0f, sceneAt(dhuhr).ring, 0.001f)
        assertEquals(0.5f, sceneAt((dhuhr + asr) / 2).ring, 0.001f)
    }

    @Test
    fun beforeFajrTheRingCountsFromLastNightsIsha() {
        val ring = sceneAt(beforeFajr).ring // 18:17 to 05:04, at 01:00

        assertEquals(0.623f, ring, 0.01f)
    }

    @Test
    fun theSunsPathMeetsTheHorizonAtSunriseAndMaghrib() {
        assertEquals(sunHeight(1.0), sunHeight(4.0), 1e-9)
        assertEquals(HORIZON, sunHeight(1.0), 0.005)
        assertEquals(1.0, sunHeight(2.5), 1e-9)
    }

    @Test
    fun theSunsPathIsSmoothWithNoCornerAnywhere() {
        val step = 0.01
        val slopes = (0 until 500).map { (sunHeight((it + 1) * step) - sunHeight(it * step)) / step }
        val turns = slopes.zipWithNext { a, b -> abs(b - a) }

        // A corner is a jump in the slope; a smooth curve's slope changes a little at a time.
        assertTrue("sharpest turn ${turns.max()}", turns.max() < 0.025)
    }

    @Test
    fun withoutTheHijriDataOfThisVersionThereIsNothingToDraw() {
        val old = parsePayload(json.replace("\"hijriDate\"", "\"unknown\""))!!

        assertNull(sceneOf(old, pick(old, dhuhr)!!, dhuhr, is24Hour = false))
    }

    @Test
    fun readsTheHijriMonthAndTheWayToRamadan() {
        val scene = sceneAt(dhuhr)

        assertEquals(HijriDate(day = 14, dayText = "14", month = "Jumada al-Ula", year = "1448", length = 30, startsOn = 1), scene.hijri)
        assertEquals("Ramadan", scene.ramadan.title)
        assertEquals("in 106 days", scene.ramadan.detail)
        assertEquals(listOf("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"), scene.weekdays)
    }

    @Test
    fun aMonthFillsItsWeeksFromTheRightDay() {
        val weeks = monthWeeks(length = 30, startsOn = 4)

        assertEquals(listOf(null, null, null, null, 1, 2, 3), weeks.first())
        assertEquals(listOf(25, 26, 27, 28, 29, 30, null), weeks.last())
        assertEquals(6, monthWeeks(length = 30, startsOn = 6).size)
    }
}
