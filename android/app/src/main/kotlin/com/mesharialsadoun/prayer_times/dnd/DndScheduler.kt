package com.mesharialsadoun.prayer_times.dnd

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * Switches Do Not Disturb on at each prayer and off again afterwards, even
 * with the app closed: it keeps the planned windows and wakes at the next
 * start or end. Nothing happens without the user's Do Not Disturb access.
 */
object DndScheduler {
    const val ACTION_CHECK = "com.mesharialsadoun.prayer_times.DND_CHECK"
    private const val PREFS = "dnd_schedule"
    private const val KEY_WINDOWS = "windows"
    private const val KEY_OURS = "ours"

    /** Keeps the app's new [json] windows and acts on them at once. */
    fun store(context: Context, json: String) {
        prefs(context).edit().putString(KEY_WINDOWS, json).apply()
        check(context)
    }

    /** Switches Do Not Disturb if a window started or ended, then waits for the next. */
    fun check(context: Context) {
        val prefs = prefs(context)
        val windows = parseWindows(prefs.getString(KEY_WINDOWS, null) ?: "[]")
        val now = System.currentTimeMillis()
        val manager = context.getSystemService(NotificationManager::class.java)
        if (manager.isNotificationPolicyAccessGranted) {
            val ours = prefs.getBoolean(KEY_OURS, false)
            when (dndChange(now, windows, filterOf(manager), ours)) {
                DndChange.TURN_ON -> {
                    manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                    prefs.edit().putBoolean(KEY_OURS, true).apply()
                }
                DndChange.TURN_OFF -> {
                    manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
                    prefs.edit().putBoolean(KEY_OURS, false).apply()
                }
                DndChange.FORGET -> prefs.edit().putBoolean(KEY_OURS, false).apply()
                DndChange.NONE -> Unit
            }
        }
        wakeAt(context, nextBoundary(now, windows))
    }

    private fun filterOf(manager: NotificationManager): PhoneFilter = when (manager.currentInterruptionFilter) {
        NotificationManager.INTERRUPTION_FILTER_ALL -> PhoneFilter.ALL
        NotificationManager.INTERRUPTION_FILTER_PRIORITY -> PhoneFilter.PRIORITY
        else -> PhoneFilter.OTHER
    }

    /** One alarm at a time, replaced each check; none when no window is left. */
    private fun wakeAt(context: Context, at: Long?) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val wake = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, DndReceiver::class.java).setAction(ACTION_CHECK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        alarms.cancel(wake)
        if (at == null) return
        // Exact where allowed (the same "Alarms and reminders" switch as the
        // alerts); otherwise Android may run it a little late. The switch can
        // be turned off between the check and the call, hence the fallback.
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()
        val setExactly = exact && runCatching {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, wake)
        }.isSuccess
        if (!setExactly) alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, wake)
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
