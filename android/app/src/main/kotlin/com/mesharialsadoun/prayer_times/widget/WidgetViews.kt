package com.mesharialsadoun.prayer_times.widget

import android.app.PendingIntent
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.os.Build
import android.os.SystemClock
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.text.style.StyleSpan
import android.view.View
import android.widget.RemoteViews
import com.mesharialsadoun.prayer_times.R
import java.util.Locale

private val CELL_IDS = intArrayOf(R.id.cell0, R.id.cell1, R.id.cell2, R.id.cell3, R.id.cell4, R.id.cell5)
private val NAME_IDS = intArrayOf(R.id.name0, R.id.name1, R.id.name2, R.id.name3, R.id.name4, R.id.name5)
private val TIME_IDS = intArrayOf(R.id.time0, R.id.time1, R.id.time2, R.id.time3, R.id.time4, R.id.time5)
private val ICON_IDS = intArrayOf(R.id.icon0, R.id.icon1, R.id.icon2, R.id.icon3, R.id.icon4, R.id.icon5)

/** The colours one redraw paints with: the chosen ones, or the layouts' own. */
private class Paint(val pill: Int?, val text: Int, val onPill: Int, val icon: Int)

/**
 * Fills [style]'s layout for this moment, or shows "open the app" once the
 * saved days have run out. Each layout has only some of these views;
 * Android skips the rest, so one renderer serves every style.
 */
fun styleViews(
    context: Context,
    style: WidgetStyle,
    payload: Payload?,
    pick: Pick?,
    now: Long,
    countdown: Boolean,
    phoneIs24Hour: Boolean,
): RemoteViews {
    val views = baseViews(context, style.layout, payload)
    val next = pick?.next
    if (payload == null || next == null) return views.showMessage(context, payload)
    val is24Hour = payload.is24Hour ?: phoneIs24Hour
    val locale = Locale.forLanguageTag(payload.lang)
    // Not on the mini widget, whose time is already large and one row tall,
    // nor before Android 8, where the strip's columns can't shrink to fit.
    val grows = style.layout != R.layout.widget_mini && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
    val growth = if (grows) textGrowth(locale) else 1f
    val sized = { text: CharSequence -> grown(text, growth) }
    val timeSize = if (grows) timeGrowth(locale) else 1f
    // In Arabic the columns' digits are centred under the names. (Not in
    // English: balancing the wider "PM" would shrink the times to fit.)
    val centred = style.columnTimes && locale.language == "ar"
    val time = { row: Row, bold: Boolean, inColumn: Boolean ->
        val clock = clockText(row.time, is24Hour, locale)
        grown(timeText(clock, bold, markerScale(locale), inColumn && centred), timeSize)
    }
    val colours = widgetPalette(context, payload)
    val paint = Paint(
        pill = colours?.pill,
        text = context.getColor(R.color.widget_text),
        onPill = colours?.onPill ?: context.getColor(R.color.widget_on_pill),
        icon = colours?.icon ?: context.getColor(R.color.widget_icon),
    )
    views.setViewVisibility(R.id.message, View.GONE)
    views.setViewVisibility(R.id.content, View.VISIBLE)
    views.tintBackground(R.id.root, colours?.card)
    views.tintBackground(R.id.next_pill, colours?.pill)
    views.setTextViewText(R.id.date, sized(pick.today.date))
    views.setTextViewText(R.id.hijri, sized(pick.today.hijri))
    views.setTextViewText(R.id.place, sized(payload.place))
    views.setTextViewText(R.id.calculated, payload.calculated)
    views.setViewVisibility(R.id.calculated, if (payload.calculated.isEmpty()) View.GONE else View.VISIBLE)
    views.clockFormats(payload.is24Hour)
    views.setViewVisibility(R.id.ampm, if (is24Hour) View.GONE else View.VISIBLE)
    views.setTextViewText(R.id.next_name, sized(next.name))
    views.setTextViewText(R.id.next_time, time(next, false, false))
    if (style.nextOnPill) {
        views.setTextColor(R.id.next_name, paint.onPill)
        views.setTextColor(R.id.next_time, paint.onPill)
    }
    views.countdownTo(next.at, now, countdown, style.countdownFormat)
    views.fillCells(pick.today, next, time, sized, paint, iconsShown = payload.calculated.isEmpty())
    return views
}

/**
 * The times shown, the next one bold on the light pill. Hidden times'
 * columns close up. The strip's icons make room for the "Calculated" mark,
 * which must never be clipped.
 */
private fun RemoteViews.fillCells(
    today: Day,
    next: Row,
    time: (Row, Boolean, Boolean) -> CharSequence,
    sized: (CharSequence) -> CharSequence,
    paint: Paint,
    iconsShown: Boolean,
) {
    CELL_IDS.forEachIndexed { i, cellId ->
        val row = today.rows.getOrNull(i)
        setViewVisibility(cellId, if (row == null || row.hidden) View.GONE else View.VISIBLE)
        if (row == null || row.hidden) return@forEachIndexed
        val highlight = row == next // never sunrise; none after Isha, as next is tomorrow's Fajr
        setInt(cellId, "setBackgroundResource", if (highlight) R.drawable.widget_pill else 0)
        tintBackground(cellId, if (highlight) paint.pill else null)
        setTextViewText(NAME_IDS[i], sized(if (highlight) bold(row.name) else row.name))
        setTextColor(NAME_IDS[i], if (highlight) paint.onPill else paint.text)
        setTextViewText(TIME_IDS[i], time(row, highlight, true))
        setTextColor(TIME_IDS[i], if (highlight) paint.onPill else paint.text)
        setViewVisibility(ICON_IDS[i], if (iconsShown) View.VISIBLE else View.GONE)
        setInt(ICON_IDS[i], "setColorFilter", if (highlight) paint.onPill else paint.icon)
    }
}

/**
 * The live clocks: as the phone shows time, or always 12- or 24-hour when
 * chosen. Set at every redraw, as an update lands on top of the old widget.
 */
private fun RemoteViews.clockFormats(forced24Hour: Boolean?) {
    fun formats(viewId: Int, twelveHour: String, twentyFourHour: String) {
        val (format12, format24) = liveClockFormats(forced24Hour, twelveHour, twentyFourHour)
        setCharSequence(viewId, "setFormat12Hour", format12)
        setCharSequence(viewId, "setFormat24Hour", format24)
    }
    formats(R.id.clock, "h:mm", "HH:mm")
    formats(R.id.clock_hours, "h", "HH")
    formats(R.id.ampm, "a", "") // hidden in 24-hour time anyway
}

/** [text] [growth] times its layout's size; unchanged at 1. */
private fun grown(text: CharSequence, growth: Float): CharSequence =
    if (growth == 1f) {
        text
    } else {
        SpannableStringBuilder(text).apply {
            setSpan(RelativeSizeSpan(growth), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    }

private fun bold(text: String) = SpannableStringBuilder(text).apply {
    setSpan(StyleSpan(Typeface.BOLD), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
}

/**
 * "5:53 PM" with a smaller "PM" ([marker] of the time's size), bold for the
 * next prayer. [centred]: an invisible "PM " before the digits balances the
 * visible one, so the digits sit in the middle of a centred column.
 */
private fun timeText(clock: ClockText, bold: Boolean, marker: Float, centred: Boolean): CharSequence {
    val layout = if (centred) centredClock(clock) else plainClock(clock)
    val text = SpannableStringBuilder(layout.text)
    fun span(what: Any, from: Int, to: Int) {
        if (from < to) text.setSpan(what, from, to, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
    }
    span(RelativeSizeSpan(marker), 0, layout.prefixEnd)
    span(ForegroundColorSpan(Color.TRANSPARENT), 0, layout.prefixEnd)
    span(RelativeSizeSpan(marker), layout.suffixStart, text.length)
    if (bold) text.setSpan(StyleSpan(Typeface.BOLD), 0, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
    return text
}

private fun baseViews(context: Context, layout: Int, payload: Payload?) =
    RemoteViews(context.packageName, layout).apply {
        // The app's language may differ from the phone's, so set either way.
        // With nothing saved yet, the phone's own direction is kept.
        payload?.let {
            setInt(R.id.root, "setLayoutDirection", if (it.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
        }
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { launch ->
            val open = PendingIntent.getActivity(
                context,
                0,
                launch,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            setOnClickPendingIntent(R.id.root, open)
        }
    }

private fun RemoteViews.showMessage(context: Context, payload: Payload?): RemoteViews {
    setViewVisibility(R.id.content, View.GONE)
    setViewVisibility(R.id.message, View.VISIBLE)
    setTextViewText(R.id.message, payload?.openApp ?: context.getString(R.string.widget_open_app))
    return this
}

/** Counts down to [at], or hides the countdown when it can't be trusted to stop at zero. */
private fun RemoteViews.countdownTo(at: Long, now: Long, shown: Boolean, format: String) {
    setViewVisibility(R.id.countdown, if (shown) View.VISIBLE else View.GONE)
    if (!shown) return
    // The countdown runs on the phone's uptime clock, so it is set from now.
    setChronometer(R.id.countdown, SystemClock.elapsedRealtime() + (at - now), format, true)
    setChronometerCountDown(R.id.countdown, true)
}
