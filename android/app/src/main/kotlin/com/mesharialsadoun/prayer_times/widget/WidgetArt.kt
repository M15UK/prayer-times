package com.mesharialsadoun.prayer_times.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapRegionDecoder
import android.graphics.BitmapShader
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Build
import android.text.TextPaint
import android.text.format.DateUtils
import android.util.Log
import java.io.IOException
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

// A widget's text can only use the phone's own fonts, so these widgets are
// drawn here, whole, as one picture. All sizes are in the design's own dp.

/** Where the time left goes on a widget with room for it. */
enum class Countdown {
    /** Not shown (it can't be trusted to stop at zero): the place stands there instead. */
    NONE,

    /** Left empty, for the phone's own ticking text to stand in. */
    LIVE,

    /** Drawn as it is now, for the app's previews. */
    DRAWN,
}

/** Where a live countdown stands, in the picture's pixels: its distance from the top and from the side the line ends at. */
data class CountdownPlace(val top: Int, val inset: Int, val textSize: Float)

class Drawn(val picture: Bitmap, val countdown: CountdownPlace?)

private const val CORNER = 28f
private const val GLASS_EDGE = 0x24FFFFFF
private const val NAVY = 0xFF16213A.toInt()
private const val WHITE_INK = 0xFFFFFFFF.toInt()
private const val SHADE_MIDDLE = 0.6f

/** Their buildings and palms are busier behind the words than the valley at each prayer. */
private const val OWN_PICTURE_SHADE = 1.25f

/** [widget] at [width] by [height] dp, with [pxPerDp] pixels to each. */
fun drawWidget(
    context: Context,
    widget: DrawnWidget,
    scene: Scene,
    look: Look,
    width: Float,
    height: Float,
    pxPerDp: Float,
    countdown: Countdown,
    now: Long,
): Drawn {
    val fit = fit(width, height, widget.width, widget.height)
    val scale = pxPerDp * fit.scale
    val picture = Bitmap.createBitmap(
        max(1, (width * pxPerDp).roundToInt()),
        max(1, (height * pxPerDp).roundToInt()),
        Bitmap.Config.ARGB_8888,
    )
    val canvas = Canvas(picture).apply { scale(scale, scale) }
    val art = WidgetArt(context, canvas, fit.width, fit.height, scene, look, countdown, now)
    art.card(widget, corner = CORNER / fit.scale, pixels = picture.width)
    art.words(widget)
    val place = art.countdownAt?.let { (top, inset) ->
        CountdownPlace((top * scale).roundToInt(), (inset * scale).roundToInt(), art.countdownSize * scale)
    }
    return Drawn(picture, place)
}

private class WidgetArt(
    private val context: Context,
    private val canvas: Canvas,
    private val width: Float,
    private val height: Float,
    private val scene: Scene,
    private val look: Look,
    private val countdown: Countdown,
    private val now: Long,
) {
    private val ink = inkOn(look)
    private val arabic = scene.locale.language == "ar"

    /** A plain card has no painting to leave room for, so its time is larger, and lower. */
    private val onCard = look is Look.Card
    private val pictured = look is Look.Prayers || look is Look.Picture

    /** Where a live countdown must stand, once drawn: from the top, and from the line's end. */
    var countdownAt: Pair<Float, Float>? = null
        private set

    /**
     * The countdown is the phone's own, in its font and its language's
     * numerals, whatever the app's language. Its Arabic ones look small.
     */
    private val timeLeft = DateUtils.formatElapsedTime(max(0, scene.nextAt - now) / DateUtils.SECOND_IN_MILLIS)
    val countdownSize = if (timeLeft.any { it in '0'..'9' }) 16f else 20f

    // ---- The card

    fun card(widget: DrawnWidget, corner: Float, pixels: Int) {
        val box = RectF(0f, 0f, width, height)
        val round = min(corner, height / 2)
        val prayer = PrayerPainting.entries[if (widget == DrawnWidget.RAMADAN) PrayerPainting.ISHA.ordinal else scene.nextSlot]
        when (look) {
            is Look.Clear -> return
            is Look.Card -> {
                canvas.drawRoundRect(box, round, round, plain(look.colour))
                if (look.colour != GLASS) return
                val edge = plain(GLASS_EDGE).apply {
                    style = Paint.Style.STROKE
                    strokeWidth = 1f
                }
                box.inset(0.5f, 0.5f)
                canvas.drawRoundRect(box, round, round, edge)
            }
            // The town is on the paintings' right. In Arabic the words start
            // there, so the picture is turned round.
            is Look.Prayers -> painting(prayer.file, prayer.shade, widget.crop, 0f, 1f, mirrored = scene.rtl, round, pixels)
            is Look.Picture -> with(look.painting) {
                painting(file, shade, widget.crop, subjectTop - PRAYER_SUBJECT_TOP, OWN_PICTURE_SHADE, mirrored = false, round, pixels)
            }
        }
    }

    private fun painting(
        file: String,
        shade: Int,
        crop: Crop,
        lower: Float,
        deeper: Float,
        mirrored: Boolean,
        round: Float,
        pixels: Int,
    ) {
        val box = RectF(0f, 0f, width, height)
        val picture = decode(file, crop, lower, pixels)
        // Never words on nothing: without its picture, the card is its shade.
        if (picture == null) {
            canvas.drawRoundRect(box, round, round, plain(shade))
            return
        }
        val place = Matrix().apply {
            setScale(width / picture.width, height / picture.height)
            if (mirrored) postScale(-1f, 1f, width / 2, 0f)
        }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        paint.shader = BitmapShader(picture, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply { setLocalMatrix(place) }
        canvas.drawRoundRect(box, round, round, paint)
        paint.shader = LinearGradient(
            0f,
            0f,
            0f,
            height,
            listOf(crop.shade, crop.middle, crop.foot).map { faded(shade, min(1f, it * deeper)) }.toIntArray(),
            floatArrayOf(0f, SHADE_MIDDLE, 1f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawRoundRect(box, round, round, paint)
        picture.recycle()
    }

    /** Only the part of the painting the card shows, no larger than it needs. */
    private fun decode(file: String, crop: Crop, lower: Float, pixels: Int): Bitmap? = try {
        context.assets.open("flutter_assets/assets/backgrounds/$file.jpg").use { stream ->
            @Suppress("DEPRECATION") // its replacement needs Android 12
            val decoder = checkNotNull(BitmapRegionDecoder.newInstance(stream, false))
            val part = cut(decoder.width, decoder.height, width, height, crop.zoom, crop.top + lower, crop.left)
            var sample = 1
            while ((part.right - part.left) / (sample * 2) >= pixels) sample *= 2
            val options = BitmapFactory.Options().apply { inSampleSize = sample }
            decoder.decodeRegion(Rect(part.left, part.top, part.right, part.bottom), options).also { decoder.recycle() }
        }
    } catch (e: IOException) {
        Log.w(TAG, "The painting $file could not be read", e)
        null
    }

    // ---- The ten widgets

    fun words(widget: DrawnWidget) = when (widget) {
        DrawnWidget.DAY -> day()
        DrawnWidget.SUN -> sunPath()
        DrawnWidget.STRIP -> strip()
        DrawnWidget.SLIM -> slim()
        DrawnWidget.NEXT -> next()
        DrawnWidget.RING -> ring()
        DrawnWidget.HIJRI_DAY -> hijriDay()
        DrawnWidget.RAMADAN -> ramadan()
        DrawnWidget.LIST -> list()
        DrawnWidget.HIJRI_MONTH -> hijriMonth()
    }

    private fun day() {
        val side = 22f
        val date = text(hijriDate(), 15f, 450)
        corner(date, side, top = 24f)
        val name = title(scene.next.name, if (pictured) 46f else 54f, room = width - 3 * side - max(date.width, 80f))
        val top = clear(name, 12f)
        atStart(name, side, top)
        time(if (pictured) 28f else 34f, 350).atStart(side, top + name.height)
        sixTimes(12f) { height - 14f - it }
    }

    private fun strip() = sixTimes(12f) { (height - it) / 2 }

    private fun slim() {
        val side = 22f
        val date = text(hijriDate(), 14f, 500)
        val under = 12.5f * TEXT_LEADING
        corner(date, side, top = (height - date.height - under) / 2)
        val time = time(27f, 400)
        val name = title(scene.next.name, 33f, room = width - 2 * side - 28f - time.width - max(date.width, 80f), leading = 1.2f)
        atStart(name, side, clear(name, (height - name.height) / 2))
        time.atStart(side + name.width + 14f, (height - time.height) / 2)
    }

    /** The date in the end corner, with the countdown under it, or the place while there is none. */
    private fun corner(date: Words, side: Float, top: Float) {
        atEnd(date, side, top)
        val under = top + date.height
        when (countdown) {
            Countdown.NONE -> atEnd(text(scene.place, 13f, 400, 0.85f, room = width * 0.3f), side, under)
            Countdown.LIVE -> countdownAt = under to side
            Countdown.DRAWN -> atEnd(Words(timeLeft, paint(countdownSize, Typeface.DEFAULT, ink.text), 1.17f), side, under)
        }
    }

    private fun next() {
        val name = title(scene.next.name, if (arabic) 36f else 38f, room = width - 36f)
        val top = clear(name, if (arabic) 16f else 12f)
        atStart(name, 18f, top)
        val time = time(if (pictured) 25f else 32f, 350, room = width - 36f)
        time.atStart(18f, if (onCard) height - 14f - time.height else top + name.height)
    }

    private fun ramadan() {
        val name = title(scene.ramadan.title, 34f, room = width - 36f)
        atStart(name, 18f, 12f)
        val detail = text(scene.ramadan.detail, if (pictured) 19f else 22f, room = width - 36f)
        atStart(detail, 18f, if (onCard) height - 14f - detail.height else 12f + name.height)
    }

    private fun hijriDay() {
        val number = text(scene.hijri.dayText, 66f, 300, leading = 1.15f, figures = "pnum")
        atStart(number, 18f, 10f)
        val month = title(scene.hijri.month, if (arabic) 28f else 30f, room = width - 36f, leading = 1.15f)
        atStart(month, 18f, 10f + number.height)
        val date = text(scene.longDate, if (arabic) 13f else 12.5f, 400, 0.9f, room = width - 36f)
        atStart(date, 18f, height - 14f - date.height)
    }

    private fun ring() {
        val radius = min(width, height) / 2 - 18f
        val circle = RectF(width / 2 - radius, height / 2 - radius, width / 2 + radius, height / 2 + radius)
        val line = plain(faded(ink.text, if (ink.isDark) 0.12f else 0.22f)).apply {
            style = Paint.Style.STROKE
            strokeWidth = 7f
            strokeCap = Paint.Cap.ROUND
        }
        canvas.drawOval(circle, line)
        line.color = ink.mark
        canvas.drawArc(circle, -90f, (if (scene.rtl) -360f else 360f) * scene.ring, false, line)
        val room = 2 * radius - 28f
        val name = title(scene.next.name, if (arabic) 27f else 25f, room)
        val time = time(21f, 450, room)
        val top = (height - name.height - time.height) / 2
        centred(name, width / 2, top)
        time.centred(width / 2, top + name.height)
    }

    private fun list() {
        val side = 18f
        var top = 14f
        if (arabic) {
            // The number in the times' own font: the calligraphy's is hard to read.
            val number = text(scene.hijri.dayText, 25f, 350)
            val month = title(scene.hijri.month, 28f, room = width - 2 * side - number.width - 8f)
            atStart(number, side, top + (month.height - number.height) / 2)
            atStart(month, side + number.width + 8f, top)
            top += month.height
        } else {
            val date = title(hijriDate(), 28f, room = width - 2 * side)
            atStart(date, side, top)
            top += date.height
        }
        atStart(text(scene.place, 13f, 400, 0.85f, room = width - 2 * side), side, top)

        val shown = scene.cells.filterNotNull()
        val timeSize = shared(shown.map { it.clock.digits }, if (arabic) 18f else 16f, room = 70f)
        val nameSize = shared(shown.map { it.name }, 15f, room = width - 2 * side - 72f)
        shown.asReversed().forEachIndexed { up, cell ->
            val middle = height - 14f - 37f * (up + 0.5f)
            val name = cellText(cell, cell.name, nameSize, 0.9f)
            val time = cellText(cell, cell.clock.digits, timeSize)
            atStart(name, side, middle - name.height / 2)
            atEnd(time, side, middle - time.height / 2)
        }
    }

    private fun sunPath() {
        val inset = 12f
        val tall = height / DrawnWidget.SUN.height
        val x = { place: Double ->
            val across = inset + (width - 2 * inset) * (place.toFloat() + 0.5f) / scene.cells.size
            if (scene.rtl) width - across else across
        }
        val y = { place: Double -> (119.5f - 97.5f * sunHeight(place).toFloat()) * tall }
        val line = plain(faded(ink.text, 0.25f)).apply {
            style = Paint.Style.STROKE
            strokeWidth = 1f
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        val horizon = y(1.0)
        canvas.drawLine(22f, horizon, width - 22f, horizon, line)
        line.strokeWidth = 2.5f
        val last = scene.cells.lastIndex.toDouble()
        canvas.drawPath(path(scene.sun, last, x, y), line.apply { color = faded(ink.text, 0.5f) })
        canvas.drawPath(path(0.0, scene.sun, x, y), line.apply { color = ink.mark })
        for (slot in scene.cells.indices) {
            val place = slot.toDouble()
            canvas.drawCircle(x(place), y(place), 3.4f, plain(if (place <= scene.sun) ink.mark else ink.text))
        }
        val glow = plain(faded(ink.mark, 0.35f)).apply { maskFilter = BlurMaskFilter(11f, BlurMaskFilter.Blur.NORMAL) }
        canvas.drawCircle(x(scene.sun), y(scene.sun), 16f, glow)
        canvas.drawCircle(x(scene.sun), y(scene.sun), 9f, plain(lighter(ink.mark, if (ink.isDark) 0.12f else 0.5f)))

        val room = width * 0.38f
        val name = title(scene.next.name, if (arabic) 26f else 22f, room, leading = if (arabic) 1.2f else 1.45f)
        val top = (if (arabic) 39f else 42f) * tall
        centred(name, width / 2, top)
        time(if (arabic) 21f else 20f, 400, room).centred(width / 2, top + name.height)
        sixTimes(inset, closeUp = false) { height - 12f - it }
    }

    private fun path(from: Double, to: Double, x: (Double) -> Float, y: (Double) -> Float) = Path().apply {
        moveTo(x(from), y(from))
        for (step in 1..PATH_STEPS) (from + (to - from) * step / PATH_STEPS).let { lineTo(x(it), y(it)) }
    }

    private fun hijriMonth() {
        val side = 24f
        val name = text(scene.next.name, 13f, 400, 0.9f, room = width * 0.3f)
        val time = time(18f, 500)
        val year = text(scene.hijri.year, 18f, 350)
        val month = title(scene.hijri.month, 34f, room = width - 2 * side - 30f - year.width - max(name.width, time.width))
        val row = max(month.height, name.height + time.height)
        val middle = 14f + row / 2
        atStart(month, side, middle - month.height / 2)
        atStart(year, side + month.width + 10f, middle - year.height / 2 + 3f)
        atEnd(name, side, middle - (name.height + time.height) / 2)
        time.atEnd(side, middle + (name.height - time.height) / 2)

        val column = (width - 32f) / scene.weekdays.size
        val x = { day: Int -> (16f + column * (day + 0.5f)).let { if (scene.rtl) width - it else it } }
        var top = 14f + row + 6f
        val daySize = shared(scene.weekdays, 11.5f, room = column - 2f)
        val days = scene.weekdays.map { text(it, daySize, 400, 0.8f) }
        days.forEachIndexed { day, words -> centred(words, x(day), top) }
        top += days.first().height + 4f

        val weeks = monthWeeks(scene.hijri.length, scene.hijri.startsOn)
        val tall = (height - 14f - top) / weeks.size
        val circle = min(18f, min(tall, column) / 2)
        weeks.forEachIndexed { week, dates ->
            val centre = top + tall * (week + 0.5f)
            dates.forEachIndexed { day, date -> if (date != null) monthDay(date, x(day), centre, circle) }
        }
    }

    private fun monthDay(date: Int, x: Float, centre: Float, circle: Float) {
        val today = date == scene.hijri.day
        if (today) canvas.drawCircle(x, centre, circle, plain(ink.text))
        val number = localDigits(date.toString(), scene.locale)
        val colour = if (ink.isDark) WHITE_INK else NAVY
        val words = if (today) text(number, 17f, 600, colour = colour, shadow = false) else text(number, 17f)
        centred(words, x, centre - words.height / 2)
    }

    // ---- The six times

    /**
     * The times in columns, their names over them, all in one size; [top] is
     * given their height. Hidden ones close up, unless they must stay under
     * the sun's path.
     */
    private fun sixTimes(inset: Float, closeUp: Boolean = true, top: (Float) -> Float) {
        val cells = if (closeUp) scene.cells.filterNotNull() else scene.cells
        val shown = cells.filterNotNull()
        val column = (width - 2 * inset) / cells.size
        val nameSize = shared(shown.map { it.name }, if (arabic) 13f else 11.5f, room = column - 2f)
        val timeSize = shared(shown.map { it.clock.digits }, if (arabic) 17f else 15f, room = column - 4f)
        val start = top((nameSize + timeSize) * TEXT_LEADING + 1f)
        cells.forEachIndexed { index, cell ->
            if (cell == null) return@forEachIndexed
            val across = inset + column * (index + 0.5f)
            val x = if (scene.rtl) width - across else across
            val name = cellText(cell, cell.name, nameSize, 0.85f)
            centred(name, x, start)
            centred(cellText(cell, cell.clock.digits, timeSize), x, start + name.height + 1f)
        }
    }

    private fun cellText(cell: Cell, words: String, size: Float, alpha: Float = 1f) =
        if (cell.isNext) text(words, size, BOLD, colour = ink.next) else text(words, size, 400, alpha)

    /** The size at which the widest of [texts] fits in [room], so none is smaller than the others. */
    private fun shared(texts: List<String>, size: Float, room: Float): Float {
        val widest = texts.maxOfOrNull { text(it, size, BOLD).width } ?: return size
        return size * min(1f, room / widest)
    }

    // ---- Words

    private class Words(val text: String, val paint: TextPaint, leading: Float) {
        val width = paint.measureText(text)
        val height = paint.textSize * leading
        val baseline = with(paint.fontMetrics) { height * -ascent / (descent - ascent) }

        /** How far below the line's top its tallest letter starts. */
        val inkTop get() = baseline + Rect().also { paint.getTextBounds(text, 0, text.length, it) }.top
    }

    /** A time with its AM or PM small beside it, on one baseline. */
    private inner class Time(private val digits: Words, private val marker: Words?) {
        private val gap = digits.paint.textSize * 0.18f
        val width = digits.width + (marker?.let { gap + it.width } ?: 0f)
        val height = digits.height

        fun atStart(inset: Float, top: Float) = draw(if (scene.rtl) this@WidgetArt.width - inset - width else inset, top)
        fun atEnd(inset: Float, top: Float) = draw(if (scene.rtl) inset else this@WidgetArt.width - inset - width, top)
        fun centred(x: Float, top: Float) = draw(x - width / 2, top)

        private fun draw(x: Float, top: Float) {
            val line = top + digits.baseline
            canvas.drawText(digits.text, if (scene.rtl) x + width - digits.width else x, line, digits.paint)
            marker?.let { canvas.drawText(it.text, if (scene.rtl) x else x + width - it.width, line, it.paint) }
        }
    }

    private fun time(size: Float, weight: Int, room: Float = Float.MAX_VALUE): Time {
        val at = { size: Float ->
            val clock = scene.next.clock
            val marker = clock.suffix.takeIf { it.isNotEmpty() }
            // One number on its own, so its digits sit as close as they are drawn.
            Time(text(clock.digits, size, weight, figures = "pnum"), marker?.let { text(it, size * 0.52f, 400, 0.9f) })
        }
        val time = at(size)
        return if (time.width <= room) time else at(size * room / time.width)
    }

    /** A prayer's or month's name: calligraphy in Arabic, a light line in English. */
    private fun title(words: String, size: Float, room: Float, leading: Float = 1.3f): Words = fitted(room, size) {
        if (arabic) Words(words, paint(it, fonts(context).calligraphy, ink.text), leading) else text(words, it * 0.78f, 300, leading = leading)
    }

    private fun text(
        words: String,
        size: Float,
        weight: Int = 400,
        alpha: Float = 1f,
        room: Float = Float.MAX_VALUE,
        leading: Float = TEXT_LEADING,
        figures: String = "tnum", // every digit equally wide, so times line up
        colour: Int = ink.text,
        shadow: Boolean = true,
    ): Words = fitted(room, size) {
        val paint = paint(it, fonts(context).text(weight), faded(colour, alpha), shadow)
        Words(words, paint.apply { fontFeatureSettings = "'$figures' 1" }, leading)
    }

    /** What [words] makes at [size], or smaller if it is wider than [room]. */
    private fun fitted(room: Float, size: Float, words: (Float) -> Words): Words {
        val full = words(size)
        return if (full.width <= room) full else words(size * room / full.width)
    }

    private fun paint(size: Float, font: Typeface, colour: Int, shadow: Boolean = true) =
        TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG).apply {
            textSize = size
            typeface = font
            color = colour
            if (shadow && pictured) setShadowLayer(10f, 0f, 1f, 0x59000000)
            if (shadow && look is Look.Clear) setShadowLayer(8f, 0f, 1f, 0x99000000.toInt())
        }

    /** [top], or lower if [words] would come closer to the card's edge: the calligraphy's الفجر stands tall. */
    private fun clear(words: Words, top: Float) = max(top, NAME_EDGE - words.inkTop)

    private fun hijriDate() = "${scene.hijri.dayText} ${scene.hijri.month}"

    private fun atStart(words: Words, inset: Float, top: Float) = draw(words, if (scene.rtl) width - inset - words.width else inset, top)
    private fun atEnd(words: Words, inset: Float, top: Float) = draw(words, if (scene.rtl) inset else width - inset - words.width, top)
    private fun centred(words: Words, x: Float, top: Float) = draw(words, x - words.width / 2, top)
    private fun draw(words: Words, x: Float, top: Float) = canvas.drawText(words.text, x, top + words.baseline, words.paint)

    private fun plain(colour: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = colour }

    private companion object {
        const val TEXT_LEADING = 1.25f
        const val BOLD = 600
        const val NAME_EDGE = 14f
        const val PATH_STEPS = 240
    }
}

/** [colour] at [alpha] of its own strength. */
private fun faded(colour: Int, alpha: Float): Int =
    (((colour ushr 24) * alpha).roundToInt() shl 24) or (colour and 0xFFFFFF)

/** [colour] mixed with [share] of white. */
private fun lighter(colour: Int, share: Float): Int = listOf(16, 8, 0).fold(0xFF shl 24) { mixed, shift ->
    val part = colour shr shift and 0xFF
    mixed or ((part + (0xFF - part) * share).roundToInt() shl shift)
}

/** The app's own fonts, read once and kept. */
private class WidgetFonts(private val context: Context) {
    private val weights = mutableMapOf<Int, Typeface>()

    val calligraphy: Typeface by lazy { read("aref_ruqaa/ArefRuqaa-Bold.ttf", null) }

    @Synchronized
    fun text(weight: Int): Typeface = weights.getOrPut(weight) { read("readex_pro/ReadexPro-Variable.ttf", weight) }

    // A font that can't be read must never leave a widget empty. Before
    // Android 8 a font can't be asked for a weight: it stays regular.
    private fun read(file: String, weight: Int?): Typeface = runCatching {
        val path = "flutter_assets/assets/fonts/$file"
        if (weight == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            Typeface.createFromAsset(context.assets, path)
        } else {
            Typeface.Builder(context.assets, path).setFontVariationSettings("'wght' $weight").build()
        }
    }.onFailure { Log.w(TAG, "The font $file could not be read", it) }.getOrNull() ?: Typeface.DEFAULT
}

@Volatile
private var loadedFonts: WidgetFonts? = null

private fun fonts(context: Context): WidgetFonts =
    loadedFonts ?: WidgetFonts(context.applicationContext).also { loadedFonts = it }
