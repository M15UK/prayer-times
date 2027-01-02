package com.mesharialsadoun.prayer_times.widget

import android.app.AlarmManager
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Bundle

/**
 * What every widget does (they differ only in DrawnWidgets.kt): redraw them
 * all. When the last one is removed, redrawing also cancels the alarm.
 */
abstract class ArtWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = refreshWidgets(context)

    // Each is a picture, so a new size is a new picture.
    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) =
        refreshWidgets(context)

    override fun onDeleted(context: Context, ids: IntArray) = forgetSetups(context, ids)

    override fun onRestored(context: Context, old: IntArray, new: IntArray) = moveSetups(context, old, new)

    override fun onDisabled(context: Context) = refreshWidgets(context)
}

// Never rename these: a widget on someone's home screen is known by its class.
class MiniWidget : ArtWidget()
class DateLocationWidget : ArtWidget()
class PrayerStripWidget : ArtWidget()
class FullHorizontalWidget : ArtWidget()
class DigitalClockWidget : ArtWidget()
class FullVerticalWidget : ArtWidget()
class DayWidget : ArtWidget()
class SunPathWidget : ArtWidget()
class SixTimesWidget : ArtWidget()
class SlimWidget : ArtWidget()
class NextPrayerWidget : ArtWidget()
class RingWidget : ArtWidget()
class HijriDayWidget : ArtWidget()
class RamadanWidget : ArtWidget()
class DayListWidget : ArtWidget()
class HijriMonthWidget : ArtWidget()
class GlassSmallWidget : ArtWidget()
class GlassWideWidget : ArtWidget()
class GlassWidget : ArtWidget()
class GlassDayWidget : ArtWidget()
class LockSmallWidget : ArtWidget()
class LockWideWidget : ArtWidget()

/**
 * Redraws the widgets when they must change, and after anything that loses
 * the alarm or moves the clock: a restart, an app update, a manual change
 * of the phone's time, or exact timing being allowed.
 */
class RefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action in REFRESH_ACTIONS) refreshWidgets(context, tickOf(intent, System.currentTimeMillis()))
    }
}

/** The manifest's actions for RefreshReceiver, plus the widget's own alarm. */
private val REFRESH_ACTIONS = setOf(
    ACTION_WAKE,
    Intent.ACTION_TIME_CHANGED,
    Intent.ACTION_BOOT_COMPLETED,
    Intent.ACTION_MY_PACKAGE_REPLACED,
    AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
)
