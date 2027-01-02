package com.mesharialsadoun.prayer_times.widget

import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.Icon
import android.os.Build
import android.util.TypedValue.COMPLEX_UNIT_DIP
import android.view.View
import android.widget.RemoteViews
import androidx.annotation.ChecksSdkIntAtLeast
import androidx.annotation.RequiresApi
import com.mesharialsadoun.prayer_times.R
import kotlin.math.min
import kotlin.math.roundToInt

// A timer's seconds, turned by the phone itself so they run without the app.
// The phone's own timer text can't use the app's font. So 00 to 59 stand
// round a wheel, which is given to a clock as its second hand: each second it
// turns by one number, and a small window shows only the one on the right.

/** Android 12 is the first whose clock takes hands from an app. */
@get:ChecksSdkIntAtLeast(api = Build.VERSION_CODES.S)
internal val CAN_TURN = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S

// The wheel, in sizes of its text: wide enough that no neighbour shows in the window.
private const val ACROSS = 20.6f
private const val NUMBER_AT = 19.1f
private const val BASE = 0.353f

/** No wheel is larger (pixels); a very large one is drawn coarser. In one colour, this is 7 MB. */
private const val MOST_ACROSS = 2600

/** Shows the seconds at [place]; the picture's own dp are [scale] of the screen's. */
@RequiresApi(Build.VERSION_CODES.S)
internal fun RemoteViews.turnSeconds(place: TimerPlace, scale: Float, colour: Int, pen: WheelPen) {
    val text = place.size * scale
    val across = ACROSS * text
    val density = min(pen.densityDpi, (MOST_ACROSS * BASE_DPI / across).toInt())
    val wheel = pen.wheel(across, text, density, place)
    val nothing = Icon.createWithBitmap(Bitmap.createBitmap(1, 1, Bitmap.Config.ALPHA_8))
    setViewVisibility(R.id.seconds_window, View.VISIBLE)
    setViewLayoutMargin(R.id.seconds_window, RemoteViews.MARGIN_LEFT, place.seconds * scale, COMPLEX_UNIT_DIP)
    setViewLayoutMargin(R.id.seconds_window, RemoteViews.MARGIN_TOP, place.base * scale - (BASE + 0.5f) * text, COMPLEX_UNIT_DIP)
    setViewLayoutWidth(R.id.seconds_window, place.secondsWidth * scale, COMPLEX_UNIT_DIP)
    setViewLayoutHeight(R.id.seconds_window, text, COMPLEX_UNIT_DIP)
    setViewLayoutWidth(R.id.seconds, across, COMPLEX_UNIT_DIP)
    setViewLayoutHeight(R.id.seconds, across, COMPLEX_UNIT_DIP)
    setViewLayoutMargin(R.id.seconds, RemoteViews.MARGIN_LEFT, -NUMBER_AT * text, COMPLEX_UNIT_DIP)
    for (part in listOf("setDial", "setHourHand", "setMinuteHand")) setIcon(R.id.seconds, part, nothing)
    setIcon(R.id.seconds, "setSecondHand", Icon.createWithBitmap(wheel))
    setColorStateList(R.id.seconds, "setSecondHandTintList", ColorStateList.valueOf(colour))
}

private const val BASE_DPI = 160f

/** Draws wheels in the app's font and [scene]'s numerals, for a screen of [densityDpi]. */
internal class WheelPen(private val fonts: WidgetFonts, private val scene: Scene, val densityDpi: Int) {
    @RequiresApi(Build.VERSION_CODES.S)
    fun wheel(across: Float, text: Float, density: Int, place: TimerPlace): Bitmap {
        val px = density / BASE_DPI
        val side = (across * px).roundToInt()
        val wheel = Bitmap.createBitmap(side, side, Bitmap.Config.ALPHA_8)
        wheel.density = density
        val canvas = Canvas(wheel)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            color = Color.WHITE
            typeface = fonts.text(place.weight)
            textSize = text * px
            fontFeatureSettings = "'tnum' 1"
        }
        val middle = side / 2f
        for (second in 0L until 60L) {
            canvas.save()
            canvas.rotate(-6f * second, middle, middle)
            val number = twoDigits(if (place.timer.since) second else 59 - second)
            canvas.drawText(localDigits(number, scene.locale), NUMBER_AT * text * px, middle + BASE * text * px, paint)
            canvas.restore()
        }
        // Shared rather than copied: the home screen gets a new picture every minute.
        return wheel.asShared()
    }
}
