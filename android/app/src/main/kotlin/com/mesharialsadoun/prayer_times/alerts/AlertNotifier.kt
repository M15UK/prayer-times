package com.mesharialsadoun.prayer_times.alerts

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import com.mesharialsadoun.prayer_times.MainActivity
import com.mesharialsadoun.prayer_times.R

/**
 * Shows a prayer alert in the app's own layout: the prayer, its time large,
 * and its name in calligraphy, on that prayer's sky, with Stop and Snooze.
 */
object AlertNotifier {
    // shortcut: the notifications plugin's own names for an opened
    // notification, so it hands the tap to the app as before
    // (FlutterLocalNotificationsPlugin.java); recheck when the plugin updates.
    private const val OPENED_FROM_NOTIFICATION = "SELECT_NOTIFICATION"
    private const val NOTIFICATION_ID = "notificationId"
    private const val PAYLOAD = "payload"

    private val skies = listOf(
        R.drawable.alert_sky_fajr,
        R.drawable.alert_sky_sunrise,
        R.drawable.alert_sky_dhuhr,
        R.drawable.alert_sky_asr,
        R.drawable.alert_sky_maghrib,
        R.drawable.alert_sky_isha,
    )

    /** Shows [alert] with its sound and pop-up (and full screen where chosen). */
    fun show(context: Context, alert: StoredAlert) = post(context, alert, loud = true)

    /**
     * Shows [alert] again without its pop-up, full screen or sound, if it is
     * still showing; one the user has swiped away stays away.
     */
    fun quieten(context: Context, alert: StoredAlert) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (manager.activeNotifications.any { it.id == alert.id }) post(context, alert, loud = false)
    }

    private fun post(context: Context, alert: StoredAlert, loud: Boolean) {
        val content = alertContent(alert.payload) ?: return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return
        val reminder = isReminderId(alert.id)
        val channel = channelOf(content.silent, reminder)
        ensureChannel(manager, channel, content)
        val open = openApp(context, alert)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channel)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
                .setPriority(if (reminder) Notification.PRIORITY_DEFAULT else Notification.PRIORITY_HIGH)
                .setDefaults(if (content.silent) 0 else Notification.DEFAULT_ALL)
        }
        builder
            .setSmallIcon(R.mipmap.ic_launcher)
            // Read out, and shown wherever Android can't show the layout.
            .setContentTitle(content.title)
            .setContentText("${content.time} · ${content.detail}")
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(views(context, alert.id, content, R.layout.alert_small))
            .setCustomHeadsUpContentView(views(context, alert.id, content, R.layout.alert_small))
            .setCustomBigContentView(views(context, alert.id, content, R.layout.alert_big))
            // A snoozed alert counts as an alarm, which Do Not Disturb at
            // prayer (priority only) lets through.
            .setCategory(if (isSnoozeId(alert.id)) Notification.CATEGORY_ALARM else Notification.CATEGORY_REMINDER)
            // On the lock screen as the phone's own privacy setting allows.
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setContentIntent(open)
            .setAutoCancel(true)
            .setShowWhen(true)
            .setWhen(alert.at)
            // The quiet copy replaces the loud one without sounding again.
            .setOnlyAlertOnce(!loud)
        if (!reminder) {
            builder.addAction(button(context, alert, AlertScheduler.ACTION_STOP, content.stop))
            builder.addAction(button(context, alert, AlertScheduler.ACTION_SNOOZE, content.snooze))
        }
        if (loud && content.overLockScreen && mayUseFullScreen(manager)) {
            builder.setFullScreenIntent(open, true)
        }
        manager.notify(alert.id, builder.build())
    }

    /** Android 14 lets the user turn full-screen alerts off for the app. */
    private fun mayUseFullScreen(manager: NotificationManager) =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE || manager.canUseFullScreenIntent()

    private fun views(context: Context, id: Int, content: AlertContent, layout: Int) =
        RemoteViews(context.packageName, layout).apply {
            val rtl = isRtl(content.title)
            setTextViewText(R.id.alert_name, content.title)
            setTextViewText(R.id.alert_time, content.time)
            setTextViewText(R.id.alert_art, artFor(id))
            setInt(R.id.alert_panel, "setBackgroundResource", skies[slotOf(id) % skies.size])
            setInt(R.id.alert_root, "setLayoutDirection", if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
            setInt(
                R.id.alert_words,
                "setBackgroundResource",
                if (rtl) R.drawable.alert_text_shade_rtl else R.drawable.alert_text_shade,
            )
            if (layout == R.layout.alert_big) setTextViewText(R.id.alert_place, content.detail)
        }

    /** Opens the app on this alert: over the lock screen if it may show there. */
    private fun openApp(context: Context, alert: StoredAlert): PendingIntent = PendingIntent.getActivity(
        context,
        alert.id,
        Intent(context, MainActivity::class.java)
            .setAction(OPENED_FROM_NOTIFICATION)
            .putExtra(NOTIFICATION_ID, alert.id)
            .putExtra(PAYLOAD, alert.payload),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private fun button(context: Context, alert: StoredAlert, action: String, label: String): Notification.Action {
        val intent = Intent(context, AlertReceiver::class.java)
            .setAction(action)
            .putExtra(AlertScheduler.EXTRA_ID, alert.id)
            .putExtra(AlertScheduler.EXTRA_PAYLOAD, alert.payload)
        val pending = PendingIntent.getBroadcast(
            context,
            alert.id,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return Notification.Action.Builder(Icon.createWithResource(context, R.mipmap.ic_launcher), label, pending)
            .build()
    }

    /**
     * Makes [id]'s channel, named in the app's language. Making one that
     * exists only renames it, so the user's own changes to it stay.
     */
    private fun ensureChannel(manager: NotificationManager, id: String, content: AlertContent) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val (name, importance) = when (id) {
            SILENT_CHANNEL -> content.silentChannel to NotificationManager.IMPORTANCE_HIGH
            // Reminders don't pop up over what the user is doing.
            REMINDER_CHANNEL -> content.reminderChannel to NotificationManager.IMPORTANCE_DEFAULT
            else -> content.soundChannel to NotificationManager.IMPORTANCE_HIGH
        }
        val channel = NotificationChannel(id, name, importance)
        // As the plugin made them: sound and vibration, except the silent one.
        channel.enableVibration(id != SILENT_CHANNEL)
        if (id == SILENT_CHANNEL) channel.setSound(null, null)
        manager.createNotificationChannel(channel)
    }
}
