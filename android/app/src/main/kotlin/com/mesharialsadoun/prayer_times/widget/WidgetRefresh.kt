package com.mesharialsadoun.prayer_times.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.text.format.DateFormat
import android.util.Log
import kotlin.math.min

private const val PREFS = "prayer_widgets"
private const val KEY_PAYLOAD = "payload"
internal const val TAG = "PrayerWidgets"

/** How often the sun and the ring move on while the screen is on. */
private const val STEP_MS = 10 * 60 * 1000L

/** Keeps the app's latest payload for the widgets. */
fun storePayload(context: Context, json: String) {
    context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        .edit()
        .putString(KEY_PAYLOAD, json)
        .apply()
}

/** The app's latest payload, or null if there is none (or it can't be read). */
fun savedPayload(context: Context): Payload? {
    val json = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_PAYLOAD, null)
    val payload = parsePayload(json)
    if (json != null && payload == null) Log.w(TAG, "The saved widget times could not be read")
    return payload
}

/**
 * Redraws every widget on the home screen for this moment, then sets the one
 * alarm for when they must change next (none if no widget is placed).
 */
fun refreshWidgets(context: Context) {
    val payload = savedPayload(context)
    val now = System.currentTimeMillis()
    val pick = payload?.let { pick(it, now) }
    // Without exact timing the redraw can be minutes late, and the countdown
    // would show minus times meanwhile, so it is hidden. (If exact timing is
    // taken away later, Android says nothing: the 30-minute update fixes it.)
    val countdown = canBeExact(context)

    // Read at every redraw, so a change of the phone's setting shows next
    // time (unless the app's Display page chose 12- or 24-hour).
    val phoneIs24Hour = DateFormat.is24HourFormat(context)

    val manager = AppWidgetManager.getInstance(context)
    var placed = false
    for (style in WIDGET_STYLES) {
        val ids = manager.getAppWidgetIds(ComponentName(context, style.provider))
        if (ids.isEmpty()) continue
        placed = true
        manager.updateAppWidget(ids, styleViews(context, style, payload, pick, now, countdown, phoneIs24Hour))
    }
    val moment = artMoment(context, payload, now)
    var moving = false
    for (widget in DrawnWidget.entries) {
        val ids = manager.getAppWidgetIds(ComponentName(context, widget.provider))
        if (ids.isEmpty()) continue
        placed = true
        moving = moving || widget.moves
        val look = lookOf(payload?.looks?.get(widget.key))
        for (id in ids) {
            val sizes = sizesOf(manager.getAppWidgetOptions(id), widget)
            manager.updateAppWidget(id, artViews(context, widget, look, moment, sizes))
        }
    }
    val wakeAt = pick?.wakeAt?.let { if (moving) min(it, now + STEP_MS) else it }
    scheduleWake(context, if (placed) wakeAt else null)
}
