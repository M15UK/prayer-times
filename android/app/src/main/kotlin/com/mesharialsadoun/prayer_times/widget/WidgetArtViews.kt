package com.mesharialsadoun.prayer_times.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.os.Bundle
import android.text.format.DateFormat
import android.util.SizeF
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.RemoteViews
import android.widget.TextClock
import com.mesharialsadoun.prayer_times.R
import java.io.ByteArrayOutputStream
import kotlin.math.min
import kotlin.math.sqrt

/**
 * What a widget's pictures may take in all, as a share of the screen's
 * pixels. Android refuses an update with more than one and a half screens.
 */
private const val SCREENS_OF_PICTURE = 1.3f

/** Everything the drawn widgets show at one moment; null [scene] until the app has saved times. */
class ArtMoment(val payload: Payload?, val scene: Scene?, val now: Long, val countdown: Countdown)

fun artMoment(context: Context, payload: Payload?, now: Long): ArtMoment {
    val scene = payload?.let { saved ->
        pick(saved, now)?.let { sceneOf(saved, it, now, saved.is24Hour ?: DateFormat.is24HourFormat(context)) }
    }
    return ArtMoment(payload, scene, now, if (canBeExact(context)) Countdown.LIVE else Countdown.NONE)
}

/** [widget] drawn for each of the [sizes] (dp) its place on the home screen can have. */
fun artViews(context: Context, widget: DrawnWidget, look: Look, moment: ArtMoment, sizes: List<SizeF>): RemoteViews {
    val drawn = sizes.map { it to artView(context, widget, look, moment, it, sizes.size) }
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
    look: Look,
    moment: ArtMoment,
    size: SizeF,
    pictures: Int,
): RemoteViews {
    val views = baseViews(context, R.layout.widget_drawn, moment.payload)
    val scene = moment.scene
    views.setViewVisibility(R.id.picture, if (scene == null) View.GONE else View.VISIBLE)
    views.setInt(R.id.root, "setBackgroundResource", if (scene == null) R.drawable.widget_background else 0)
    if (scene == null) return views.showMessage(context, moment.payload)

    val screen = context.resources.displayMetrics
    val most = SCREENS_OF_PICTURE * screen.widthPixels * screen.heightPixels / pictures
    val pxPerDp = min(screen.density, sqrt(most / (size.width * size.height)))
    val drawn = drawWidget(context, widget, scene, look, size.width, size.height, pxPerDp, moment.countdown, moment.now)
    views.setViewVisibility(R.id.message, View.GONE)
    views.setImageViewBitmap(R.id.picture, drawn.picture)
    views.setContentDescription(R.id.picture, spoken(widget, scene))
    // The picture can be drawn at fewer pixels than the screen has.
    views.placeCountdown(drawn.countdown, screen.density / pxPerDp, scene, look, moment.now)
    return views
}

/** Stands the ticking countdown where the picture left room for it. */
private fun RemoteViews.placeCountdown(place: CountdownPlace?, grow: Float, scene: Scene, look: Look, now: Long) {
    setViewVisibility(R.id.content, if (place == null) View.GONE else View.VISIBLE)
    if (place == null) return
    // Two that differ only in their shadow, which can't be changed from here.
    val shadowed = look !is Look.Card
    val shown = if (shadowed) R.id.countdown else R.id.countdown_plain
    setViewVisibility(if (shadowed) R.id.countdown_plain else R.id.countdown, View.GONE)
    val inset = (place.inset * grow).toInt()
    setInt(R.id.content, "setGravity", Gravity.TOP or if (scene.rtl) Gravity.LEFT else Gravity.RIGHT)
    setViewPadding(R.id.content, inset, (place.top * grow).toInt(), inset, 0)
    setTextViewTextSize(shown, TypedValue.COMPLEX_UNIT_PX, place.textSize * grow)
    setTextColor(shown, inkOn(look).text)
    countdownTo(scene.nextAt, now, shown = true, format = "%s", viewId = shown)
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

/** [widget] on [look] as a PNG for the app's own pages, or null until times are saved. */
fun previewPng(context: Context, widget: DrawnWidget, look: Look): ByteArray? {
    val moment = artMoment(context, savedPayload(context), System.currentTimeMillis())
    val scene = moment.scene ?: return null
    val countdown = if (moment.countdown == Countdown.LIVE) Countdown.DRAWN else Countdown.NONE
    val density = context.resources.displayMetrics.density
    val drawn = drawWidget(context, widget, scene, look, widget.width, widget.height, density, countdown, moment.now)
    return png(drawn.picture)
}

/**
 * One of the first six [width] by [height] dp, as [previewPng] gives the
 * others. Only on the screen's own thread: these are made of real views.
 */
fun stylePng(context: Context, style: WidgetStyle, width: Float, height: Float): ByteArray? {
    val payload = savedPayload(context) ?: return null
    val now = System.currentTimeMillis()
    val pick = pick(payload, now) ?: return null
    val frame = FrameLayout(context)
    val views = styleViews(context, style, payload, pick, now, canBeExact(context), DateFormat.is24HourFormat(context))
    frame.addView(views.apply(context, frame).also(::tellTime))
    val density = context.resources.displayMetrics.density
    val (across, down) = (width * density).toInt() to (height * density).toInt()
    val exactly = { size: Int -> View.MeasureSpec.makeMeasureSpec(size, View.MeasureSpec.EXACTLY) }
    frame.measure(exactly(across), exactly(down))
    frame.layout(0, 0, across, down)
    val picture = Bitmap.createBitmap(across, down, Bitmap.Config.ARGB_8888)
    frame.draw(Canvas(picture))
    return png(picture)
}

/** A clock stays blank until it is on screen, or is given its format. */
private fun tellTime(view: View) {
    if (view is TextClock) view.format12Hour = view.format12Hour
    if (view is ViewGroup) for (i in 0 until view.childCount) tellTime(view.getChildAt(i))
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
