package com.mesharialsadoun.prayer_times.widget

// What a widget's timer counts, and when the widgets must be drawn again.
// Pure Kotlin with no Android parts, so it is tested on the computer.

private const val MINUTE_MS = 60 * 1000L

/** How long a timer counts up from a prayer before it turns to the next one. */
private const val SINCE_MS = 30 * MINUTE_MS

/** How often the sun and the ring move on while the screen is on. */
private const val STEP_MS = 10 * MINUTE_MS

/** What a timer counts: up from the prayer [row] when [since], else down to it. */
data class Timer(val row: Row, val since: Boolean) {
    // Counting down, a moment short of a whole minute is already the minute
    // below, so it changes on the clock's own minute and the seconds are 59
    // less the clock's.
    private fun left(now: Long) = (if (since) now - row.at else row.at - now - 1).coerceAtLeast(0)

    /** The hours and minutes with the colon before the seconds: "20:" or "1:06:". */
    fun minutes(now: Long): String {
        val minutes = left(now) / MINUTE_MS
        return if (minutes < 60) "$minutes:" else "${minutes / 60}:${twoDigits(minutes % 60)}:"
    }

    fun seconds(now: Long): String = twoDigits(left(now) / 1000 % 60)
}

internal fun twoDigits(number: Long) = number.toString().padStart(2, '0')

/** The timer at [now]: up from a prayer for its first half hour, then down to [next]. */
fun timerAt(payload: Payload, next: Row, now: Long): Timer {
    val last = payload.days.asSequence().flatMap { it.rows }.lastOrNull { it.counts && it.at <= now }
    return if (last != null && now - last.at < SINCE_MS) Timer(last, since = true) else Timer(next, since = false)
}

/**
 * When to draw the widgets again: at [changes] (the next prayer or midnight)
 * at the latest, each minute while one is [ticking], and each ten minutes
 * while one only shows how far the day has got.
 */
fun wakeAt(now: Long, changes: Long, ticking: Boolean, moving: Boolean): Long {
    val step = if (ticking) MINUTE_MS else STEP_MS
    return if (ticking || moving) minOf((now / step + 1) * step, changes) else changes
}

/** Whether a widget that only moves is due at the tick [at]. */
fun isStep(at: Long): Boolean = at / MINUTE_MS % (STEP_MS / MINUTE_MS) == 0L
