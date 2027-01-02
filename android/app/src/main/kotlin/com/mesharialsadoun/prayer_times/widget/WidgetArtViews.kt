package com.mesharialsadoun.prayer_times.widget

import android.app.PendingIntent
import android.app.WallpaperManager
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Bitmap
import android.icu.text.MeasureFormat
import android.icu.util.Measure
import android.icu.util.MeasureUnit
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.text.format.DateFormat
import android.text.format.DateUtils
import android.util.SizeF
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.RemoteViews
import com.mesharialsadoun.prayer_times.R
import java.io.ByteArrayOutputStream
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.sqrt

/**
 * What a widget's pictures may take in all, as a share of the screen's
 * pixels. Android refuses an update with more than one and a half screens.
 */
private const val SCREENS_OF_PICTURE = 1.3f

/** Everything the widgets show at one moment; null [scene] until the app has saved times. */
class ArtMoment(val payload: Payload?, val scene: Scene?, val now: Long, val countdown: Countdown)

fun artMoment(context: Context, payload: Payload?, now: Long): ArtMoment {
    val scene = payload?.let { saved ->
        pick(saved, now)?.let { sceneOf(saved, it, now, saved.is24Hour ?: DateFormat.is24HourFormat(context)) }
    }
    return ArtMoment(payload, scene, now, if (canBeExact(context)) Countdown.LIVE else Countdown.NONE)
}

/** [widget] drawn for each of the [sizes] (dp) its place on the home screen can have. */
fun artViews(context: Context, widget: DrawnWidget, setup: Setup, moment: ArtMoment, sizes: List<SizeF>): RemoteViews {
    val drawn = sizes.map { it to artView(context, widget, setup, moment, it, sizes.size) }
    return when {
        drawn.size == 1 -> drawn.single().second
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> RemoteViews(drawn.toMap())
        // Before Android 12: one lying down and one upright.
        else -> RemoteViews(drawn.maxBy { it.first.width }.second, drawn.minBy { it.first.width }.second)
    }
}

private fun artView(
    context: Context,
    widget: DrawnWidget,
    setup: Setup,
    moment: ArtMoment,
    size: SizeF,
    pictures: Int,
): RemoteViews {
    val views = baseViews(context, moment.payload)
    val scene = moment.scene
    views.setViewVisibility(R.id.picture, if (scene == null) View.GONE else View.VISIBLE)
    views.setViewVisibility(R.id.seconds_window, View.GONE)
    views.setViewVisibility(R.id.content, View.GONE)
    val card = if (scene == null && setup.look !is Look.Lock) R.drawable.widget_background else 0
    views.setInt(android.R.id.background, "setBackgroundResource", card)
    if (scene == null) return views.showMessage(context, moment.payload, small = size.width < SMALL)

    val screen = context.resources.displayMetrics
    val most = SCREENS_OF_PICTURE * screen.widthPixels * screen.heightPixels / pictures
    val pxPerDp = min(screen.density, sqrt(most / (size.width * size.height)))
    val wall = if (setup.look is Look.Glass) wallpaperColour(context) else null
    val blurred = wall != null && HOME_SCREEN_BLURS
    val drawn = drawWidget(
        context, widget, scene, setup, size.width, size.height, pxPerDp, moment.countdown, moment.now,
        wall = if (blurred) null else wall,
    )
    if (blurred && wall != null && setup.look is Look.Glass) {
        views.setInt(android.R.id.background, "setBackgroundColor", glassOn(setup.look.level, wall))
    }
    views.setViewVisibility(R.id.message, View.GONE)
    views.setImageViewBitmap(R.id.picture, drawn.picture)
    views.setContentDescription(R.id.picture, spoken(widget, setup.parts, scene, timerInWords(context, setup, moment)))
    if (CAN_TURN && (drawn.timer != null || drawn.clock != null)) {
        views.setViewLayoutWidth(R.id.stage, size.width, TypedValue.COMPLEX_UNIT_DIP)
        views.setViewLayoutHeight(R.id.stage, size.height, TypedValue.COMPLEX_UNIT_DIP)
    }
    val ink = inkOn(setup.look).text
    drawn.timer?.let {
        if (CAN_TURN) {
            views.turnSeconds(it, drawn.scale, ink, WheelPen(fonts(context), scene, screen.densityDpi))
        } else {
            views.standTimer(it, drawn.scale * screen.density, moment.now, ink)
        }
    }
    drawn.clock?.let { views.standClock(it, size.width, drawn.scale, screen.density, moment.payload?.is24Hour, ink) }
    return views
}

/** Samsung blurs the wallpaper behind a widget whose own background is see-through. */
private val HOME_SCREEN_BLURS =
    Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && Build.MANUFACTURER.equals("samsung", ignoreCase = true)

/** Where the wallpaper can't be asked for its colours. */
private const val MIDDLE_GREY = 0xFF808080.toInt()

/** The lightest of the wallpaper's main colours, where light words are hardest to read. */
private fun wallpaperColour(context: Context): Int {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) return MIDDLE_GREY
    val colours = WallpaperManager.getInstance(context).getWallpaperColors(WallpaperManager.FLAG_SYSTEM) ?: return MIDDLE_GREY
    return listOfNotNull(colours.primaryColor, colours.secondaryColor, colours.tertiaryColor)
        .maxBy { it.luminance() }
        .toArgb()
}

/** "Until Isha, 1 hour, 6 minutes", or null while no timer runs on it. */
private fun timerInWords(context: Context, setup: Setup, moment: ArtMoment): String? {
    val scene = moment.scene
    if (scene == null || Part.TIMER !in setup.parts || !moment.countdown.runs) return null
    val minutes = abs(moment.now - scene.timer.row.at) / DateUtils.MINUTE_IN_MILLIS
    val parts = listOf(Measure(minutes / 60, MeasureUnit.HOUR), Measure(minutes % 60, MeasureUnit.MINUTE))
    val long = MeasureFormat.getInstance(scene.locale, MeasureFormat.FormatWidth.WIDE)
        .formatMeasures(*parts.drop(if (minutes < 60) 1 else 0).toTypedArray())
    return "${TimerWords(context, scene).of(scene.timer)}, $long"
}

/** Before Android 12: the phone's own timer where the picture left room for it, in the phone's font. */
private fun RemoteViews.standTimer(place: TimerPlace, px: Float, now: Long, colour: Int) {
    val at = place.timer.row.at
    setViewVisibility(R.id.content, View.VISIBLE)
    setViewVisibility(R.id.chronometer, View.VISIBLE)
    setViewVisibility(R.id.clock, View.GONE)
    setInt(R.id.content, "setGravity", Gravity.TOP or Gravity.LEFT)
    setViewPadding(R.id.content, (place.left * px).toInt(), ((place.base - place.size) * px).toInt(), 0, 0)
    setTextViewTextSize(R.id.chronometer, TypedValue.COMPLEX_UNIT_PX, place.size * px)
    setTextColor(R.id.chronometer, colour)
    // It runs on the phone's uptime clock, so it is set from now.
    setChronometer(R.id.chronometer, SystemClock.elapsedRealtime() + (at - now), null, true)
    setChronometerCountDown(R.id.chronometer, !place.timer.since)
}

/** The phone's own clock, for when the app can't draw the time again each minute. */
private fun RemoteViews.standClock(
    place: ClockPlace,
    width: Float,
    scale: Float,
    density: Float,
    forced24Hour: Boolean?,
    colour: Int,
) {
    val px = { dp: Float -> (dp * scale * density).toInt() }
    val (format12, format24) = liveClockFormats(forced24Hour, "h:mm", "HH:mm")
    setViewVisibility(R.id.content, View.VISIBLE)
    setViewVisibility(R.id.chronometer, View.GONE)
    setViewVisibility(R.id.clock, View.VISIBLE)
    setInt(R.id.content, "setGravity", Gravity.TOP or Gravity.CENTER_HORIZONTAL)
    setViewPadding(R.id.content, px(place.left), px(place.top), (width * density).toInt() - px(place.right), 0)
    setTextViewTextSize(R.id.clock, TypedValue.COMPLEX_UNIT_PX, place.size * scale * density)
    setTextColor(R.id.clock, colour)
    setCharSequence(R.id.clock, "setFormat12Hour", format12)
    setCharSequence(R.id.clock, "setFormat24Hour", format24)
}

private fun baseViews(context: Context, payload: Payload?) =
    RemoteViews(context.packageName, R.layout.widget_drawn).apply {
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { launch ->
            val open = PendingIntent.getActivity(
                context,
                0,
                launch,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            setOnClickPendingIntent(android.R.id.background, open)
        }
        // The app's language may differ from the phone's. With nothing saved
        // yet, the phone's own direction is kept.
        payload?.let {
            setInt(R.id.message, "setLayoutDirection", if (it.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
        }
    }

private const val SMALL = 110f

private fun RemoteViews.showMessage(context: Context, payload: Payload?, small: Boolean): RemoteViews {
    setViewVisibility(R.id.message, View.VISIBLE)
    setTextViewTextSize(R.id.message, TypedValue.COMPLEX_UNIT_SP, if (small) 8f else 12f)
    setTextViewText(R.id.message, payload?.openApp ?: context.getString(R.string.widget_open_app))
    return this
}

/** The sizes (dp) a widget's place on the home screen can have, upright and lying down. */
fun sizesOf(options: Bundle, widget: DrawnWidget): List<SizeF> {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        @Suppress("DEPRECATION") // its replacement needs Android 13
        val sizes = options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            ?.filter { it.width > 0 && it.height > 0 }
            ?.distinct()
        if (!sizes.isNullOrEmpty()) return sizes
    }
    val dp = { option: String -> options.getInt(option).toFloat() }
    val upright = dp(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) to dp(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
    val lying = dp(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH) to dp(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
    val known = listOf(upright, lying).filter { (width, height) -> width > 0 && height > 0 }.distinct()
    // A home screen that says nothing gets the size it was designed at.
    return known.ifEmpty { listOf(widget.width to widget.height) }.map { (width, height) -> SizeF(width, height) }
}

/** The lightest colour of the wall the app's own pages show widgets on (homeScreenWall in widget_preview.dart). */
private const val PREVIEW_WALL = 0xFF7FA3B5.toInt()

/** [widget] as [setup] has it, as a PNG for the app's own pages, or null until times are saved. */
fun previewPng(context: Context, widget: DrawnWidget, setup: Setup): ByteArray? {
    // At the whole minute: the page shows many, drawn one after another, and their timers must agree.
    val minute = System.currentTimeMillis() / DateUtils.MINUTE_IN_MILLIS * DateUtils.MINUTE_IN_MILLIS
    val moment = artMoment(context, savedPayload(context), minute)
    val scene = moment.scene ?: return null
    val drawn = drawWidget(
        context, widget, scene, setup, widget.width, widget.height, context.resources.displayMetrics.density,
        if (moment.countdown.runs) Countdown.DRAWN else Countdown.DRAWN_NONE, moment.now, PREVIEW_WALL,
    )
    return png(drawn.picture)
}

private fun png(picture: Bitmap): ByteArray = ByteArrayOutputStream().use {
    picture.compress(Bitmap.CompressFormat.PNG, 100, it)
    it.toByteArray()
}

/**
 * Asks the home screen to add the widget of [provider], shown as [preview]
 * if there is one; it then asks the user where. False if this phone's home
 * screen can't be asked.
 */
fun askToAdd(context: Context, provider: Class<out AppWidgetProvider>, preview: RemoteViews? = null): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
    val manager = AppWidgetManager.getInstance(context)
    if (!manager.isRequestPinAppWidgetSupported) return false
    val extras = Bundle().apply { putParcelable(AppWidgetManager.EXTRA_APPWIDGET_PREVIEW, preview) }
    return manager.requestPinAppWidget(ComponentName(context, provider), extras, null)
}
