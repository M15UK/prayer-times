package com.mesharialsadoun.prayer_times.dnd

import org.json.JSONArray

/** From one moment to another, in milliseconds since 1970 (UTC). */
data class DndWindow(val start: Long, val end: Long)

/** The phone's Do Not Disturb setting, as far as the app cares. */
enum class PhoneFilter { ALL, PRIORITY, OTHER }

/** What to do with Do Not Disturb now. */
enum class DndChange {
    /** A prayer has started: silence the phone (priority only). */
    TURN_ON,

    /** Its time is over and the app silenced the phone: let it ring again. */
    TURN_OFF,

    /** The user changed Do Not Disturb themselves: leave it and forget it. */
    FORGET,
    NONE,
}

/**
 * Decides at [now] from the [windows] the app planned, the phone's [filter],
 * and whether the app itself turned Do Not Disturb on ([ours]). The user's
 * own Do Not Disturb is never undone.
 */
fun dndChange(now: Long, windows: List<DndWindow>, filter: PhoneFilter, ours: Boolean): DndChange {
    val inside = windows.any { now >= it.start && now < it.end }
    return when {
        inside && !ours && filter == PhoneFilter.ALL -> DndChange.TURN_ON
        !inside && ours && filter == PhoneFilter.PRIORITY -> DndChange.TURN_OFF
        !inside && ours -> DndChange.FORGET
        else -> DndChange.NONE
    }
}

/** The next start or end after [now], to wake at; null when none is left. */
fun nextBoundary(now: Long, windows: List<DndWindow>): Long? =
    windows.flatMap { listOf(it.start, it.end) }.filter { it > now }.minOrNull()

/** The windows the app sent (lib/data/alert_channel.dart); broken ones are skipped. */
fun parseWindows(json: String): List<DndWindow> {
    val array = runCatching { JSONArray(json) }.getOrNull() ?: return emptyList()
    return (0 until array.length()).mapNotNull { index ->
        runCatching {
            val window = array.getJSONObject(index)
            DndWindow(window.getLong("start"), window.getLong("end"))
        }.getOrNull()?.takeIf { it.end > it.start }
    }
}
