package com.mesharialsadoun.prayer_times.widget

import java.util.Locale
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.pow

// What the drawn widgets show at one moment. Pure Kotlin with no Android
// parts, so it is tested on the computer.

/** One of the six times, ready to draw. */
data class Cell(val name: String, val clock: ClockText, val isNext: Boolean)

/** Everything a drawn widget may show at one moment, in the app's language. */
class Scene(
    val rtl: Boolean,
    val locale: Locale,
    val place: String,
    val next: Cell,
    val nextAt: Long,
    /** The next prayer's place among the six, 0 Fajr to 5 Isha. */
    val nextSlot: Int,
    /** The six times in order; null where the user hid one. */
    val cells: List<Cell?>,
    /** Where the day has got to: 0 at Fajr, 1 at sunrise, to 5 at Isha. */
    val sun: Double,
    /** How far it is from the last prayer (0) to the next (1). */
    val ring: Float,
    val hijri: HijriDate,
    val longDate: String,
    val ramadan: Ramadan,
    val weekdays: List<String>,
)

/** The scene at [now], or null when the saved times are too old to have one. */
fun sceneOf(payload: Payload, pick: Pick, now: Long, is24Hour: Boolean): Scene? {
    val drawn = pick.today.drawn ?: return null
    val next = pick.next ?: return null
    val locale = Locale.forLanguageTag(payload.lang)
    val cell = { row: Row -> Cell(row.name, clockText(row.time, is24Hour, locale), row == next) }
    val rows = pick.today.rows
    return Scene(
        rtl = payload.rtl,
        locale = locale,
        // Times the user moved say so beside the place, as in the app.
        place = listOf(payload.place, payload.calculated).filter { it.isNotEmpty() }.joinToString(" · "),
        next = cell(next),
        nextAt = next.at,
        nextSlot = next.slot,
        cells = List(SLOTS) { slot -> rows.firstOrNull { it.slot == slot && !it.hidden }?.let(cell) },
        sun = sunAt(rows, now),
        ring = ringAt(rows, next, now),
        hijri = drawn.hijri,
        longDate = drawn.longDate,
        ramadan = drawn.ramadan,
        weekdays = payload.weekdays,
    )
}

private const val SLOTS = 6
private const val DAY_MS = 24 * 60 * 60 * 1000L

private fun sunAt(rows: List<Row>, now: Long): Double {
    val last = rows.lastOrNull { it.at <= now } ?: return 0.0
    val next = rows.firstOrNull { it.at > now } ?: return last.slot.toDouble()
    return last.slot + (next.slot - last.slot) * (now - last.at).toDouble() / (next.at - last.at)
}

private fun ringAt(rows: List<Row>, next: Row, now: Long): Float {
    val prayers = rows.filter { it.counts }
    // Before Fajr the last prayer was yesterday's Isha, which isn't saved;
    // today's a day earlier is within a couple of minutes of it.
    val last = prayers.lastOrNull { it.at <= now }?.at ?: ((prayers.lastOrNull() ?: return 0f).at - DAY_MS)
    return ((now - last).toFloat() / (next.at - last)).coerceIn(0f, 1f)
}

/** The horizon's height on the sun's path, where it rises and sets. */
const val HORIZON = 0.2

private const val NOON = 2.5
private const val PATH_WIDTH = 1.202
private const val PATH_ROUNDNESS = 2.15

/**
 * The height of the sun's path at [place] (0 Fajr to 5 Isha): 1 at its top,
 * [HORIZON] at sunrise and Maghrib, near 0 at night. One bell-shaped curve,
 * so the line has no corner anywhere.
 */
fun sunHeight(place: Double): Double = exp(-(abs(place - NOON) / PATH_WIDTH).pow(PATH_ROUNDNESS))

private const val WEEK = 7

/** A month's days in weeks from Sunday, null where a week starts or ends outside it. */
fun monthWeeks(length: Int, startsOn: Int): List<List<Int?>> {
    val days = List(startsOn) { null } + (1..length)
    return days.chunked(WEEK) { week -> week + List(WEEK - week.size) { null } }
}
