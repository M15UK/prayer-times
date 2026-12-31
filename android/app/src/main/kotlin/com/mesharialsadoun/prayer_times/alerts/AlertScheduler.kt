package com.mesharialsadoun.prayer_times.alerts

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * Shows each prayer alert at its moment, even with the app closed, and makes
 * it go quiet a minute later. It keeps the app's planned alerts and wakes at
 * the next moment something is due, like dnd/DndScheduler.kt.
 */
object AlertScheduler {
    const val ACTION_CHECK = "com.mesharialsadoun.prayer_times.ALERT_CHECK"
    const val ACTION_STOP = "com.mesharialsadoun.prayer_times.ALERT_STOP"
    const val ACTION_SNOOZE = "com.mesharialsadoun.prayer_times.ALERT_SNOOZE"
    const val EXTRA_ID = "id"
    const val EXTRA_PAYLOAD = "payload"
    private const val TAG = "PrayerAlerts"
    private const val PREFS = "prayer_alerts"
    private const val KEY_WAITING = "waiting"
    private const val KEY_SHOWING = "showing"

    /** Swaps the waiting alerts for the app's [json] plan, keeping snoozed ones whose time still alerts. */
    fun replace(context: Context, json: String) {
        save(context, waiting = mergePlan(System.currentTimeMillis(), waiting(context), parseAlerts(json)))
        check(context)
    }

    /** Adds the one alert in [json], e.g. snoozed from the app's page. */
    fun add(context: Context, json: String) {
        parseAlerts("[$json]").forEach { addAlert(context, it) }
        check(context)
    }

    /** Takes alert [id] away, waiting or showing, which stops its sound. */
    fun cancel(context: Context, id: Int) {
        save(
            context,
            waiting = waiting(context).filterNot { it.id == id },
            showing = showing(context).filterNot { it.alert.id == id },
        )
        context.getSystemService(NotificationManager::class.java).cancel(id)
        check(context)
    }

    /** Takes alert [id] away and brings it back after its Snooze minutes, as an alarm. */
    fun snooze(context: Context, id: Int, payload: String) {
        val minutes = alertContent(payload)?.snoozeMinutes ?: return
        val snoozed = StoredAlert(snoozeIdFor(id), System.currentTimeMillis() + minutes * 60_000L, payload)
        // One save: never the alert taken away without its snoozed copy.
        save(
            context,
            waiting = waiting(context).filterNot { it.id == id || it.id == snoozed.id } + snoozed,
            showing = showing(context).filterNot { it.alert.id == id },
        )
        context.getSystemService(NotificationManager::class.java).cancel(id)
        check(context)
    }

    /** Shows what is due, quietens what has been loud for a minute, then waits for the next. */
    fun check(context: Context) {
        val step = alertStep(System.currentTimeMillis(), waiting(context), showing(context))
        step.loud.forEach { attempt(it) { AlertNotifier.show(context, it) } }
        step.quieten.forEach { attempt(it) { AlertNotifier.quieten(context, it) } }
        save(context, step.waiting, step.showing)
        wakeAt(context, step.wakeAt)
    }

    /** One alert that can't be shown must not keep the next alarm from being set below. */
    private fun attempt(alert: StoredAlert, show: () -> Unit) {
        runCatching(show).onFailure { Log.e(TAG, "Alert ${alert.id} could not be shown", it) }
    }

    private fun addAlert(context: Context, alert: StoredAlert) =
        save(context, waiting = waiting(context).filterNot { it.id == alert.id } + alert)

    private fun waiting(context: Context) = parseAlerts(prefs(context).getString(KEY_WAITING, null) ?: "[]")

    private fun showing(context: Context) = parseShowing(prefs(context).getString(KEY_SHOWING, null) ?: "[]")

    private fun save(
        context: Context,
        waiting: List<StoredAlert> = waiting(context),
        showing: List<ShowingAlert> = showing(context),
    ) = prefs(context).edit()
        .putString(KEY_WAITING, alertsJson(waiting))
        .putString(KEY_SHOWING, showingJson(showing))
        .apply()

    /** One alarm at a time, replaced each check; none when nothing is left. */
    private fun wakeAt(context: Context, at: Long?) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val wake = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, AlertReceiver::class.java).setAction(ACTION_CHECK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        alarms.cancel(wake)
        if (at == null) return
        // Exact where the "Alarms and reminders" switch allows; otherwise
        // Android may run it a little late. The switch can be turned off
        // between the check and the call, hence the fallback.
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()
        val setExactly = exact && runCatching {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, wake)
        }.isSuccess
        if (!setExactly) alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, wake)
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
