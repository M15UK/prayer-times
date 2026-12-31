package com.mesharialsadoun.prayer_times.alerts

import org.json.JSONArray
import org.json.JSONObject

/**
 * The planning behind the prayer alerts, kept apart from Android so it can be
 * tested on its own. Ids, payloads and channels match what the app sends
 * (lib/data/prayer_alerts.dart, lib/data/alert_payload.dart).
 */

/** One alert to show at [at] (milliseconds since 1970, UTC), carrying its [payload]. */
data class StoredAlert(val id: Int, val at: Long, val payload: String)

/** An alert shown loud (popping up, maybe full screen) [since] that moment. */
data class ShowingAlert(val alert: StoredAlert, val since: Long)

/** How long an alert stays loud before it is shown again quietly (the app's page closes then too). */
const val LOUD_MS = 60_000L

/**
 * An alert found this late (the phone was off, say) is dropped, not shown.
 * Anything sooner still sounds: without exact timing Android may run late.
 */
const val LATE_MS = 10 * 60_000L

/** The plugin's channel ids, kept so the user's channel settings carry over. */
const val PRAYER_CHANNEL = "prayer_alerts"
const val SILENT_CHANNEL = "prayer_silent"
const val REMINDER_CHANNEL = "prayer_reminders"

private const val SNOOZE_OFFSET = 25
private const val REMINDER_OFFSET = 50

/** Each time's name in Arabic, written in calligraphy on the alert. */
private val PRAYER_ART = listOf("الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء")

/**
 * The font features [word] is drawn with: Aref Ruqaa's usual end-of-word ق
 * has no dots, so a word ending in ق takes the font's alternate ق
 * (justification alternates), which is whole, with its tail and both dots.
 */
fun artFeatures(word: String): String? = if (word.endsWith("ق")) "'jalt' 1" else null

/**
 * Which time an id is for, as the app's Prayer index: 0 Fajr to 5 Isha.
 * Never negative, as in Dart, even for an id another app made up.
 */
fun slotOf(id: Int): Int = id.mod(SNOOZE_OFFSET)

fun isReminderId(id: Int): Boolean = id % 100 >= REMINDER_OFFSET

/** True for a snoozed alert. (Ids from before Step 12 had nine digits.) */
fun isSnoozeId(id: Int): Boolean {
    val slot = id % 100
    return id >= 1_000_000_000 && slot >= SNOOZE_OFFSET && slot < SNOOZE_OFFSET + PRAYER_ART.size
}

/** The id an alert gets once snoozed; a snoozed alert keeps its own. */
fun snoozeIdFor(id: Int): Int = if (isSnoozeId(id)) id else id + SNOOZE_OFFSET

/**
 * The app's new plan, keeping snoozed alerts whose time still alerts (not
 * just its reminder), and alerts already due at [now] that haven't shown yet:
 * the app plans only what is still to come.
 */
fun mergePlan(now: Long, waiting: List<StoredAlert>, planned: List<StoredAlert>): List<StoredAlert> {
    val stillAlerting = planned.filterNot { isReminderId(it.id) }.map { slotOf(it.id) }.toSet()
    return waiting.filter { it.at <= now || isSnoozeId(it.id) && slotOf(it.id) in stillAlerting } + planned
}

/** What to do at a moment: alerts to show, loud ones to quieten, and what is left. */
data class AlertStep(
    val loud: List<StoredAlert>,
    val quieten: List<StoredAlert>,
    val waiting: List<StoredAlert>,
    val showing: List<ShowingAlert>,
    /** When to look again, or null when nothing is left. */
    val wakeAt: Long?,
)

fun alertStep(now: Long, waiting: List<StoredAlert>, showing: List<ShowingAlert>): AlertStep {
    val (due, later) = waiting.partition { it.at <= now }
    val loud = due.filter { now - it.at < LATE_MS }
    val (spent, stillLoud) = showing.partition { now - it.since >= LOUD_MS }
    val nowShowing = stillLoud + loud.map { ShowingAlert(it, since = now) }
    val wakeAt = (later.map { it.at } + nowShowing.map { it.since + LOUD_MS }).minOrNull()
    return AlertStep(loud, spent.map { it.alert }, later, nowShowing, wakeAt)
}

fun alertsJson(alerts: List<StoredAlert>): String =
    JSONArray(alerts.map { alertObject(it) }).toString()

fun showingJson(showing: List<ShowingAlert>): String =
    JSONArray(showing.map { alertObject(it.alert).put("since", it.since) }).toString()

/** The alerts in [json] (as the app or [alertsJson] wrote them); none if it can't be read. */
fun parseAlerts(json: String): List<StoredAlert> = objects(json).map { alertOf(it) }

fun parseShowing(json: String): List<ShowingAlert> =
    objects(json).map { ShowingAlert(alertOf(it), since = it.getLong("since")) }

private fun alertObject(alert: StoredAlert) =
    JSONObject().put("id", alert.id).put("at", alert.at).put("payload", alert.payload)

private fun alertOf(json: JSONObject) =
    StoredAlert(json.getInt("id"), json.getLong("at"), json.getString("payload"))

private fun objects(json: String): List<JSONObject> = runCatching {
    val array = JSONArray(json)
    List(array.length()) { array.getJSONObject(it) }
}.getOrDefault(emptyList())

/** What one alert shows and does, read from its payload. */
data class AlertContent(
    val title: String,
    val time: String,
    val detail: String,
    val silent: Boolean,
    val snoozeMinutes: Int,
    val overLockScreen: Boolean,
    val stop: String,
    val snooze: String,
    /** The channels' names in the app's language, for Android's settings page. */
    val soundChannel: String,
    val silentChannel: String,
    val reminderChannel: String,
)

/** [payload] read, or null if it is broken or not ours. */
fun alertContent(payload: String): AlertContent? = runCatching {
    val json = JSONObject(payload)
    val labels = json.getJSONObject("labels")
    AlertContent(
        title = json.getString("title"),
        time = json.getString("time"),
        detail = json.getString("detail"),
        silent = json.getString("kind") == "silent",
        snoozeMinutes = json.getInt("snoozeMinutes"),
        overLockScreen = json.getBoolean("overLockScreen"),
        stop = labels.getString("stop"),
        snooze = labels.getString("snooze"),
        soundChannel = labels.getString("soundChannel"),
        silentChannel = labels.getString("silentChannel"),
        reminderChannel = labels.getString("reminderChannel"),
    )
}.getOrNull()

/** Each kind of alert keeps its own channel: a channel's sound can't change once made. */
fun channelOf(silent: Boolean, reminder: Boolean): String = when {
    silent -> SILENT_CHANNEL
    reminder -> REMINDER_CHANNEL
    else -> PRAYER_CHANNEL
}

fun artFor(id: Int): String = PRAYER_ART[slotOf(id) % PRAYER_ART.size]

/**
 * Where a 12-hour time's AM or PM starts ("11:57 AM" -> 5), with its space,
 * so it can be shown small as the app does; null when there is none.
 */
fun clockMarkerStart(time: String): Int? {
    val space = time.lastIndexOf(' ')
    return if (space > 0 && time.substring(space).none { it.isDigit() }) space else null
}

/** True when [text]'s first letter is written right to left (Arabic). */
fun isRtl(text: String): Boolean = text.firstOrNull { Character.isLetter(it) }?.let {
    val direction = Character.getDirectionality(it)
    direction == Character.DIRECTIONALITY_RIGHT_TO_LEFT ||
        direction == Character.DIRECTIONALITY_RIGHT_TO_LEFT_ARABIC
} ?: false
