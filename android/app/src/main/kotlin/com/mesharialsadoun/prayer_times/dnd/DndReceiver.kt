package com.mesharialsadoun.prayer_times.dnd

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Wakes at each planned start or end, and after a restart, an app update, a
 * change of the phone's clock or of exact timing, to switch Do Not Disturb
 * as planned.
 */
class DndReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            DndScheduler.ACTION_CHECK,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
            -> DndScheduler.check(context)
        }
    }
}
