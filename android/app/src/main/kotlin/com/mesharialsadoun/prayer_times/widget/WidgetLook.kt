package com.mesharialsadoun.prayer_times.widget

import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt

// What a drawn widget stands on, and the colours that read on it. Pure
// Kotlin with no Android parts, so it is tested on the computer.

/**
 * A painting of the app's (assets/backgrounds). [subjectTop] is how far down
 * its town or ridge begins (as in app_theme.dart), and [shade] its own
 * deepest colour, laid thinly over it so the words read.
 */
enum class Painting(val key: String, val file: String, val subjectTop: Float, val shade: Int) {
    VALLEY("valley", "valley", 0.433f, 0xFF0C2230.toInt()),
    RIYADH("riyadh", "riyadh", 0.4263f, 0xFF1D1B3A.toInt()),
    AL_GHAT("alGhat", "al_ghat", 0.453f, 0xFF3A0F1E.toInt()),
    AL_GHAT_ROAD("alGhatRoad", "al_ghat_road", 0.4622f, 0xFF22263A.toInt()),
}

/** The valley at each of the six times (the full-screen alerts' paintings), Fajr to Isha. */
enum class PrayerPainting(val file: String, val shade: Int) {
    FAJR("alert_fajr", 0xFF08222C.toInt()),
    SUNRISE("alert_sunrise", 0xFF15262F.toInt()),
    DHUHR("alert_dhuhr", 0xFF0C2A4E.toInt()),
    ASR("alert_asr", 0xFF14294A.toInt()),
    MAGHRIB("alert_maghrib", 0xFF3A0C2C.toInt()),
    ISHA("alert_isha", 0xFF040A1C.toInt()),
}

/** Where the minaret's tip is in every [PrayerPainting], as a share of its height. */
const val PRAYER_SUBJECT_TOP = 0.545f

sealed interface Look {
    /** The valley as it is at the next prayer's time: it changes through the day. */
    data object Prayers : Look

    data class Picture(val painting: Painting) : Look

    /** A plain card of one colour (ARGB). */
    data class Card(val colour: Int) : Look

    /** No card: the words straight on the wallpaper. */
    data object Clear : Look
}

const val GLASS = 0xB30E172D.toInt()
const val WHITE = 0xF2FFFFFF.toInt()

private val OWN_COLOUR = Regex("#[0-9A-Fa-f]{6}")

/** The look saved as [saved] (lib/data/widget_looks.dart), or the prayers' picture if it isn't one. */
fun lookOf(saved: String?): Look = when {
    saved == null -> Look.Prayers
    saved == "glass" -> Look.Card(GLASS)
    saved == "white" -> Look.Card(WHITE)
    saved == "clear" -> Look.Clear
    OWN_COLOUR.matches(saved) -> Look.Card(OPAQUE or saved.drop(1).toInt(16))
    else -> Painting.entries.firstOrNull { it.key == saved }?.let { Look.Picture(it) } ?: Look.Prayers
}

private const val OPAQUE = 0xFF shl 24
private const val WHITE_INK = 0xFFFFFFFF.toInt()
private const val NAVY_INK = 0xFF14203A.toInt()
private const val GOLD = 0xFFFFD58A.toInt()
private const val BROWN = 0xFF8A4B00.toInt()
private const val AMBER = 0xFFE8A33A.toInt()

/** The least contrast for words: a little under 4.5, as no ink reaches that on every middling colour. */
private const val READABLE = 4.0

/**
 * The colours drawn on a look: [text], the [next] prayer in the six times,
 * and the [mark]s (the ring and the sun's path).
 */
data class Ink(val text: Int, val next: Int, val mark: Int) {
    val isDark get() = text == NAVY_INK
}

fun inkOn(look: Look): Ink {
    if (look !is Look.Card) return Ink(WHITE_INK, GOLD, GOLD)
    val card = look.colour
    // Dark glass stays dark whatever wallpaper shows through it.
    val text = if (contrast(WHITE_INK, card) >= contrast(NAVY_INK, card)) WHITE_INK else NAVY_INK
    val next = listOf(GOLD, BROWN).firstOrNull { contrast(it, card) >= READABLE } ?: text
    return Ink(text, next, if (next == BROWN) AMBER else next)
}

/** How far apart two colours are in brightness, 1 (the same) to 21 (WCAG 2). */
fun contrast(a: Int, b: Int): Double {
    val (dark, light) = listOf(luminance(a), luminance(b)).sorted()
    return (light + 0.05) / (dark + 0.05)
}

private fun luminance(colour: Int): Double {
    val (red, green, blue) = listOf(16, 8, 0).map { shift ->
        val part = (colour shr shift and 0xFF) / 255.0
        if (part <= 0.04045) part / 12.92 else ((part + 0.055) / 1.055).pow(2.4)
    }
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue
}

/** A part of a picture, in its own pixels. */
data class Cut(val left: Int, val top: Int, val right: Int, val bottom: Int)

/**
 * The part of a painting that covers a card of [width] by [height]: [zoom]
 * times closer than its whole width, from [top] (a share of its height) and
 * [left] (0 its left side, 1 its right). Never past the painting's edges.
 */
fun cut(
    imageWidth: Int,
    imageHeight: Int,
    width: Float,
    height: Float,
    zoom: Float,
    top: Float,
    left: Float,
): Cut {
    val shape = height / width
    val cutWidth = min(imageWidth / zoom, imageHeight / shape)
    val cutHeight = cutWidth * shape
    val x = ((imageWidth - cutWidth) * left).roundToInt()
    val y = (imageHeight * top).coerceIn(0f, max(0f, imageHeight - cutHeight)).roundToInt()
    return Cut(
        x,
        y,
        min(imageWidth, x + cutWidth.roundToInt()),
        min(imageHeight, y + cutHeight.roundToInt()),
    )
}

/** A widget's design [scale]d to its size, and the room it then has, in the design's own dp. */
data class Fit(val scale: Float, val width: Float, val height: Float)

/** The largest a design fits in [width] by [height]; any room left over goes to it too. */
fun fit(width: Float, height: Float, designWidth: Float, designHeight: Float): Fit {
    val scale = min(width / designWidth, height / designHeight)
    return Fit(scale, width / scale, height / scale)
}
