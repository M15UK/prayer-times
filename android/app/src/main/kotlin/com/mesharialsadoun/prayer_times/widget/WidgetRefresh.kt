package com.mesharialsadoun.prayer_times.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.util.Log

private const val PREFS = "prayer_widgets"
private const val KEY_PAYLOAD = "payload"
internal const val TAG = "PrayerWidgets"

/** Keeps the app's latest payload for the widgets. */
fun storePayload(context: Context, json: String) {
    prefs(context).edit().putString(KEY_PAYLOAD, json).apply()
}

/** The app's latest payload, or null if there is none (or it can't be read). */
fun savedPayload(context: Context): Payload? {
    val json = prefs(context).getString(KEY_PAYLOAD, null)
    val payload = parsePayload(json)
    if (json != null && payload == null) Log.w(TAG, "The saved widget times could not be read")
    return payload
}

// ---- Each copy's own choices

private fun setupKey(id: Int) = "setup_$id"

private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

/** What the copy [id] of a widget stands on and shows, as the app wrote it; null before it was ever drawn. */
fun savedSetup(context: Context, id: Int): String? = prefs(context).getString(setupKey(id), null)

fun saveSetup(context: Context, id: Int, setup: String) = prefs(context).edit().putString(setupKey(id), setup).apply()

/** Forgets the copies [ids], removed from the home screen. */
fun forgetSetups(context: Context, ids: IntArray) =
    prefs(context).edit().apply { ids.forEach { remove(setupKey(it)) } }.apply()

/** Gives the copies that had [old] ids their choices back under [new] ones, after a move to another phone. */
fun moveSetups(context: Context, old: IntArray, new: IntArray) {
    val saved = old.map { savedSetup(context, it) }
    forgetSetups(context, old)
    new.zip(saved).forEach { (id, setup) -> setup?.let { saveSetup(context, id, it) } }
}

/** One widget on the home or lock screen. */
class Placed(val id: Int, val widget: DrawnWidget, val setup: String)

/**
 * Every placed widget. One seen for the first time takes the choices its
 * kind has in the app at that moment, and from then on keeps its own.
 */
fun placedWidgets(context: Context, payload: Payload?): List<Placed> {
    val manager = AppWidgetManager.getInstance(context)
    return DrawnWidget.entries.flatMap { widget ->
        manager.getAppWidgetIds(ComponentName(context, widget.provider)).map { id ->
            val setup = savedSetup(context, id) ?: payload?.looks?.get(widget.key) ?: NO_CHOICES
            if (payload != null && savedSetup(context, id) == null) saveSetup(context, id, setup)
            Placed(id, widget, setup)
        }
    }
}

private const val NO_CHOICES = "{}"

// ---- Drawing

/**
 * Draws every widget for this moment, then sets the one alarm for when they
 * must change next (none if no widget is placed). At a [tick] only those
 * that changed with it are drawn.
 */
fun refreshWidgets(context: Context, tick: Long? = null) {
    val payload = savedPayload(context)
    val now = System.currentTimeMillis()
    val moment = artMoment(context, payload, now)
    val manager = AppWidgetManager.getInstance(context)
    val placed = placedWidgets(context, payload).map { it to setupOf(it.setup, it.widget) }
    for ((copy, setup) in placed) {
        val due = tick == null || copy.widget.ticks(setup.parts) || copy.widget.moves && isStep(tick)
        if (!due) continue
        val sizes = sizesOf(manager.getAppWidgetOptions(copy.id), copy.widget)
        manager.updateAppWidget(copy.id, artViews(context, copy.widget, setup, moment, sizes))
    }
    val changes = payload?.let { pick(it, now) }?.wakeAt
    if (placed.isEmpty() || changes == null) return scheduleWake(context, null)
    // Without exact timing a redraw can be minutes late, so nothing ticks.
    // (If it is taken away later, Android says nothing: the 30-minute update
    // fixes it.)
    val ticking = moment.countdown == Countdown.LIVE && placed.any { (copy, setup) -> copy.widget.ticks(setup.parts) }
    val at = wakeAt(now, changes, ticking, moving = placed.any { (copy) -> copy.widget.moves })
    scheduleWake(context, at, isTick = at < changes)
}
