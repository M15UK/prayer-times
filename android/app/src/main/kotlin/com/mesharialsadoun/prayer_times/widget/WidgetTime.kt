package com.mesharialsadoun.prayer_times.widget

import java.text.DateFormatSymbols
import java.util.Locale

// Pure Kotlin, so it is tested on the computer.

/**
 * The (12-hour, 24-hour) formats for a live clock: as given, so the clock
 * follows the phone, or both the same when [forced24Hour] chooses one.
 */
fun liveClockFormats(forced24Hour: Boolean?, twelveHour: String, twentyFourHour: String): Pair<String, String> =
    when (forced24Hour) {
        null -> twelveHour to twentyFourHour
        true -> twentyFourHour to twentyFourHour
        false -> twelveHour to twelveHour
    }

/** A clock time ready to show: its digits and, in 12-hour time, AM or PM (else empty). */
data class ClockText(val digits: String, val suffix: String)

private val HOURS_MINUTES = Regex("""(\d{2}):(\d{2})""")

/**
 * A timetable time ("17:53") as the phone shows times: unchanged in 24-hour
 * time, otherwise "5:53" with "PM" in [locale]'s words; in Arabic numerals
 * ("٥:٥٣" with "م") in Arabic. Anything that isn't a valid time is shown as
 * it is.
 */
fun clockText(time: String, is24Hour: Boolean, locale: Locale): ClockText {
    val match = HOURS_MINUTES.matchEntire(time) ?: return ClockText(time, "")
    val hour = match.groupValues[1].toInt()
    if (is24Hour || hour > 23) return ClockText(localDigits(time, locale), "")
    val amPm = DateFormatSymbols.getInstance(locale).amPmStrings
    val twelveHour = if (hour % 12 == 0) 12 else hour % 12
    return ClockText(localDigits("$twelveHour:${match.groupValues[2]}", locale), amPm[if (hour < 12) 0 else 1])
}

/** [text] in Arabic numerals (٠ to ٩) when [locale] is Arabic, as the app shows them. */
fun localDigits(text: String, locale: Locale): String =
    if (locale.language != "ar") text else text.map { if (it in '0'..'9') '٠' + (it - '0') else it }.joinToString("")

/**
 * How much larger the widgets draw their words and times in [locale]:
 * Arabic letters and digits look smaller than Latin ones at one size.
 */
fun textGrowth(locale: Locale): Float = if (locale.language == "ar") 1.25f else 1f

/** How big AM or PM (ص or م) is beside a time, as a share of the time. */
fun markerScale(locale: Locale): Float = if (locale.language == "ar") 0.85f else 0.7f

/** How much larger the widgets draw times in [locale]: Arabic digits look small. */
fun timeGrowth(locale: Locale): Float = if (locale.language == "ar") 1.4f else 1f

/**
 * A time as drawn: [text], with the part before [prefixEnd] drawn invisible
 * and the part from [suffixStart] (AM or PM) drawn small.
 */
data class ClockLayout(val text: String, val prefixEnd: Int, val suffixStart: Int)

/** "5:53 PM", or just the digits in 24-hour time. */
fun plainClock(clock: ClockText): ClockLayout =
    ClockLayout(if (clock.suffix.isEmpty()) clock.digits else "${clock.digits} ${clock.suffix}", 0, clock.digits.length)

/**
 * "م ٥:٥٣ م", whose first م and space are invisible: they balance the
 * visible one, so the digits sit in the middle of a centred column.
 */
fun centredClock(clock: ClockText): ClockLayout {
    if (clock.suffix.isEmpty()) return plainClock(clock)
    val prefix = "${clock.suffix} "
    return ClockLayout("$prefix${clock.digits} ${clock.suffix}", prefix.length, prefix.length + clock.digits.length)
}
