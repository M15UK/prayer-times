package com.mesharialsadoun.prayer_times.widget

import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Test

class WidgetTimeTest {
    private val english = Locale.ENGLISH
    private val arabic = Locale.forLanguageTag("ar")

    @Test
    fun twentyFourHourTimeIsShownAsTheTimetableGivesIt() {
        assertEquals(ClockText("17:53", ""), clockText("17:53", is24Hour = true, english))
    }

    @Test
    fun twelveHourTimeSplitsOffAmOrPm() {
        assertEquals(ClockText("5:53", "PM"), clockText("17:53", is24Hour = false, english))
        assertEquals(ClockText("5:04", "AM"), clockText("05:04", is24Hour = false, english))
    }

    @Test
    fun midnightAndNoonAreTwelve() {
        assertEquals(ClockText("12:05", "AM"), clockText("00:05", is24Hour = false, english))
        assertEquals(ClockText("12:30", "PM"), clockText("12:30", is24Hour = false, english))
    }

    @Test
    fun arabicHasArabicNumeralsAndItsOwnAmPm() {
        assertEquals(ClockText("٥:٥٣", "م"), clockText("17:53", is24Hour = false, arabic))
        assertEquals(ClockText("٥:٠٤", "ص"), clockText("05:04", is24Hour = false, arabic))
        assertEquals(ClockText("١٧:٥٣", ""), clockText("17:53", is24Hour = true, arabic))
    }

    @Test
    fun liveClocksFollowThePhoneUnlessAFormatIsChosen() {
        // (12-hour format, 24-hour format) handed to the live clock.
        assertEquals("h" to "HH", liveClockFormats(forced24Hour = null, "h", "HH"))
        assertEquals("h" to "h", liveClockFormats(forced24Hour = false, "h", "HH"))
        assertEquals("HH" to "HH", liveClockFormats(forced24Hour = true, "h", "HH"))
    }

    @Test
    fun arabicTextIsDrawnLargerWithALargerAmPm() {
        // Arabic letters and digits look smaller than Latin ones at one size.
        assertEquals(1f, textGrowth(english), 0f)
        assertEquals(1.25f, textGrowth(arabic), 0f)
        assertEquals(0.7f, markerScale(english), 0f)
        assertEquals(0.85f, markerScale(arabic), 0f)
    }

    @Test
    fun arabicTimesGrowMoreThanTheWords() {
        assertEquals(1f, timeGrowth(english), 0f)
        assertEquals(1.4f, timeGrowth(arabic), 0f)
    }

    @Test
    fun arabicTimesGetATallerBoxSoTheyShowAtFullSize() {
        assertEquals(24f, timeBoxDp(english), 0f)
        assertEquals(32f, timeBoxDp(arabic), 0f)
    }

    @Test
    fun arabicColumnTimesAreJustTheNumberSoItSitsInTheMiddle() {
        // Each column sits under its prayer's name, so ص/م add nothing.
        assertEquals(ClockText("٥:٥٣", ""), columnClock(ClockText("٥:٥٣", "م"), arabic))
        assertEquals(ClockText("5:53", "PM"), columnClock(ClockText("5:53", "PM"), english))
    }

    @Test
    fun anythingElseIsShownAsItIs() {
        assertEquals(ClockText("soon", ""), clockText("soon", is24Hour = false, english))
        assertEquals(ClockText("25:00", ""), clockText("25:00", is24Hour = false, english))
    }
}
