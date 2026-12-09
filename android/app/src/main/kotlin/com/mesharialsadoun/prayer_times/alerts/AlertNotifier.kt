package com.mesharialsadoun.prayer_times.alerts

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.Icon
import android.os.Build
import android.text.SpannableString
import android.text.Spanned
import android.text.style.RelativeSizeSpan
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

    // The calligraphy's height in the pop-up and in the opened alert.
    private const val ART_SMALL_DP = 30f
    private const val ART_BIG_DP = 40f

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
            setTextViewText(R.id.alert_time, clock(content.time))
            // One height for every prayer, so the names match in size.
            val artDp = if (layout == R.layout.alert_big) ART_BIG_DP else ART_SMALL_DP
            setImageViewBitmap(R.id.alert_art, artBitmap(context, artFor(id), artDp))
            setInt(R.id.alert_panel, "setBackgroundResource", skies[slotOf(id) % skies.size])
            setInt(R.id.alert_root, "setLayoutDirection", if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
            setInt(
                R.id.alert_words,
                "setBackgroundResource",
                if (rtl) R.drawable.alert_text_shade_rtl else R.drawable.alert_text_shade,
            )
            if (layout == R.layout.alert_big) setTextViewText(R.id.alert_place, content.detail)
        }

    /** [time] with its AM or PM small, as the app shows it, so the time fits. */
    private fun clock(time: String): CharSequence = clockMarkerStart(time)?.let { start ->
        SpannableString(time).apply {
            setSpan(RelativeSizeSpan(0.55f), start, time.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    } ?: time

    /**
     * [word] in the calligraphy font as a white image, [sizeDp] tall in its
     * letters: a notification can't use the app's own fonts (the phone shows
     * its plain one instead), but it can show an image.
     */
    private fun artBitmap(context: Context, word: String, sizeDp: Float): Bitmap {
        val density = context.resources.displayMetrics.density
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textSize = sizeDp * density
            // A font that fails to load must never stop the alert showing.
            typeface = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                runCatching { context.resources.getFont(R.font.aref_ruqaa_bold) }
                    .getOrDefault(Typeface.DEFAULT_BOLD)
            } else {
                Typeface.DEFAULT_BOLD
            }
            setShadowLayer(4 * density, 0f, 0f, 0x40000000)
            fontFeatureSettings = artFeatures(word)
        }
        val bounds = Rect().also { paint.getTextBounds(word, 0, word.length, it) }
        val margin = (6 * density).toInt() // room for the shadow
        val bitmap = Bitmap.createBitmap(
            bounds.width() + 2 * margin,
            bounds.height() + 2 * margin,
            Bitmap.Config.ARGB_8888,
        )
        Canvas(bitmap).drawText(word, margin - bounds.left.toFloat(), margin - bounds.top.toFloat(), paint)
        return bitmap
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
