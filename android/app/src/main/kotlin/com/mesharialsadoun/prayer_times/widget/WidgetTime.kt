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
 * The height (dp) of a column's time in [locale]. It must not follow the
 * text (see values-v26/widget_styles.xml), and Arabic at its larger size
 * needs about 31 to show whole.
 */
fun timeBoxDp(locale: Locale): Float = if (locale.language == "ar") 32f else 24f

/**
 * A time in a widget's centred column, under its prayer's name: in Arabic
 * just the number, so it sits in the middle (ص/م would push it aside, and
 * the column's place in the day already says which it is).
 */
fun columnClock(clock: ClockText, locale: Locale): ClockText =
    if (locale.language == "ar") ClockText(clock.digits, "") else clock
