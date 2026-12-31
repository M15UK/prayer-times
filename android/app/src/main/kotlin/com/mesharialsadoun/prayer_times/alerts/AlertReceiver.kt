package com.mesharialsadoun.prayer_times.alerts

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Wakes when a prayer alert is due or has been loud for a minute, hears its
 * Stop and Snooze buttons (with the app closed too), and plans again after a
 * restart, an app update, a change of the phone's clock or of exact timing.
 */
class AlertReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(AlertScheduler.EXTRA_ID, 0)
        when (intent.action) {
            AlertScheduler.ACTION_STOP -> AlertScheduler.cancel(context, id)
            AlertScheduler.ACTION_SNOOZE ->
                intent.getStringExtra(AlertScheduler.EXTRA_PAYLOAD)?.let { AlertScheduler.snooze(context, id, it) }
            AlertScheduler.ACTION_CHECK,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
            -> AlertScheduler.check(context)
        }
    }
}
