package com.mesharialsadoun.prayer_times.widget

import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapRegionDecoder
import android.graphics.BitmapShader
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Build
import android.text.TextPaint
import android.util.Log
import com.mesharialsadoun.prayer_times.R
import java.io.IOException
import kotlin.math.max
import kotlin.math.min

// What every widget is drawn with: its card, and words and timers in the
// app's own fonts, which a widget's own text can't use. All sizes are in the
// design's own dp.

/** How a picture's timers and clocks run; only some [runs] timers at all. */
enum class Countdown(val runs: Boolean) {
    /** The phone won't let the app draw on the minute, so a timer would be wrong, and a clock is the phone's own. */
    NONE(false),

    /** The picture has the minutes, and the phone turns the seconds (WidgetWheel.kt). */
    LIVE(true),

    /** Drawn whole as it is now, for the app's previews. */
    DRAWN(true),

    /** A preview of [NONE]. */
    DRAWN_NONE(false),
}

/** A card's corner, where the home screen doesn't round it itself. */
const val CORNER = 28f

private const val GLASS_EDGE = 0x24FFFFFF
private const val SHADE_MIDDLE = 0.6f

/** Their buildings and palms are busier behind the words than the valley at each prayer. */
private const val OWN_PICTURE_SHADE = 1.25f

/** The short words around a timer, in the app's language whatever the phone's is. */
internal class TimerWords(context: Context, scene: Scene) {
    private val words = context.createConfigurationContext(
        Configuration(context.resources.configuration).apply { setLocale(scene.locale) },
    )
    val since: String = words.getString(R.string.timer_since)
    val until: String = words.getString(R.string.timer_until)
    val ago: String = words.getString(R.string.timer_ago)
    val left: String = words.getString(R.string.timer_left)
    val adhan: String = words.getString(R.string.timer_adhan)

    /** "Since Maghrib" or "Until Isha". */
    fun of(timer: Timer) = "${if (timer.since) since else until} ${timer.row.name}"
}

/** Where a picture left room for a live timer: [left] is the whole timer's, [seconds] only its seconds'. */
internal data class TimerPlace(
    val timer: Timer,
    val left: Float,
    val seconds: Float,
    val secondsWidth: Float,
    val base: Float,
    val size: Float,
    val weight: Int,
)

/** Where the phone's own clock must stand, centred between [left] and [right]. */
internal data class ClockPlace(val left: Float, val right: Float, val top: Float, val size: Float)

internal class WidgetPen(
    val context: Context,
    val canvas: Canvas,
    val width: Float,
    val height: Float,
    val scene: Scene,
    val setup: Setup,
    val countdown: Countdown,
    private val now: Long,
) {
    val look = setup.look
    val ink = inkOn(look)
    val arabic = scene.locale.language == "ar"
    val words = TimerWords(context, scene)

    /** A plain card has no painting to leave room for, so its time is larger, and lower. */
    val onCard = look is Look.Card || look is Look.Glass
    val pictured = look is Look.Prayers || look is Look.Picture

    /** Where the live timer and clock must stand, once drawn. */
    var timerPlace: TimerPlace? = null
        private set
    var clockPlace: ClockPlace? = null

    fun shows(part: Part) = part in setup.parts

    /** Whether a timer runs here, and the prayer to name: the one it counts, else the next. */
    val times = shows(Part.TIMER) && countdown.runs
    val main get() = if (times) scene.timed else scene.next

    /** Whether [cell] is the one of the six to mark: the same prayer. */
    fun isMain(cell: Cell) = if (times) cell.isTimed else cell.isNext

    // ---- The card

    /** [wall] is the wallpaper's colour when the glass must be drawn here, null when the home screen has it. */
    fun card(widget: DrawnWidget, corner: Float, line: Float, pixels: Int, wall: Int?) {
        val box = RectF(0f, 0f, width, height)
        val round = min(corner, height / 2)
        val prayer = PrayerPainting.entries[if (widget == DrawnWidget.RAMADAN) PrayerPainting.ISHA.ordinal else scene.nextSlot]
        when (look) {
            is Look.Clear, is Look.Lock -> return
            is Look.Glass -> {
                wall?.let { canvas.drawRoundRect(box, round, round, plain(glassOn(look.level, it))) }
                edge(box, round, line)
            }
            is Look.Card -> {
                canvas.drawRoundRect(box, round, round, plain(look.colour))
                if (look.colour != GLASS) return
                box.inset(0.5f, 0.5f)
                canvas.drawRoundRect(box, round, round, stroke(GLASS_EDGE, 1f))
            }
            // The town is on the paintings' right. In Arabic the words start
            // there, so the picture is turned round.
            is Look.Prayers -> painting(prayer.file, prayer.shade, widget.crop, 0f, 1f, mirrored = scene.rtl, round, pixels)
            is Look.Picture -> with(look.painting) {
                painting(file, shade, widget.crop, subjectTop - PRAYER_SUBJECT_TOP, OWN_PICTURE_SHADE, mirrored = false, round, pixels)
            }
        }
    }

    /** The glass's edge: a thin line that catches the light at two opposite corners. */
    private fun edge(box: RectF, round: Float, line: Float) {
        val light = stroke(0, line)
        light.color = 0xFF shl 24
        light.shader = LinearGradient(
            0f,
            0f,
            width,
            height,
            intArrayOf(0xF2FFFFFF.toInt(), 0x66FFFFFF, 0x33FFFFFF, 0x4DFFFFFF, 0xB8FFFFFF.toInt()),
            floatArrayOf(0f, 0.25f, 0.5f, 0.75f, 1f),
            Shader.TileMode.CLAMP,
        )
        box.inset(line / 2, line / 2)
        canvas.drawRoundRect(box, round - line / 2, round - line / 2, light)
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

    // ---- Words

    class Words(val text: String, val paint: TextPaint, leading: Float) {
        val width = paint.measureText(text)
        val height = paint.textSize * leading
        val baseline = with(paint.fontMetrics) { height * -ascent / (descent - ascent) }

        /** How far below the line's top its tallest letter starts. */
        val inkTop get() = baseline + Rect().also { paint.getTextBounds(text, 0, text.length, it) }.top
    }

    /** A prayer's or month's name as the largest thing there: calligraphy in Arabic, a light line in English. */
    fun title(name: String, size: Float, room: Float, leading: Float = 1.3f): Words = fitted(room, size) {
        if (arabic) calligraphy(name, it, ink.text, leading) else text(name, it * 0.78f, 300, leading = leading)
    }

    /** A prayer's name among other words: calligraphy in Arabic, which needs to be larger, bold in English. */
    fun name(name: String, size: Float, room: Float = Float.MAX_VALUE, colour: Int = ink.text, weight: Int = BOLD): Words =
        fitted(room, size) {
            if (arabic) calligraphy(name, it * 1.45f, colour) else text(name, it, weight, colour = colour)
        }

    private fun calligraphy(name: String, size: Float, colour: Int, leading: Float = TEXT_LEADING) =
        Words(name, paint(size, fonts(context).calligraphy, colour), leading)

    fun text(
        words: String,
        size: Float,
        weight: Int = 400,
        alpha: Float = 1f,
        room: Float = Float.MAX_VALUE,
        leading: Float = TEXT_LEADING,
        figures: String = "pnum", // as drawn; "tnum" makes every digit equally wide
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

    /** The size at which the widest of [texts] fits in [room], so none is smaller than the others. */
    fun shared(texts: List<String>, size: Float, room: Float): Float {
        val widest = texts.maxOfOrNull { text(it, size, BOLD).width } ?: return size
        return size * min(1f, room / widest)
    }

    private fun paint(size: Float, font: Typeface, colour: Int, shadow: Boolean = true) =
        TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG).apply {
            textSize = size
            typeface = font
            color = colour
            if (shadow) this@WidgetPen.shadow?.let { (spread, dark) -> setShadowLayer(spread, 0f, 1f, dark) }
        }

    /** What lifts the words off a picture, the wallpaper or dark glass: how far it spreads, and its colour. */
    private val shadow = when {
        pictured -> 10f to 0x59000000
        look is Look.Clear -> 8f to 0x99000000.toInt()
        look is Look.Glass && !ink.isDark -> 4f to 0x47000000
        else -> null
    }

    /** [top], or lower if [words] would come closer to the card's edge: the calligraphy's الفجر stands tall. */
    fun clear(words: Words, top: Float) = max(top, NAME_EDGE - words.inkTop)

    fun hijriDate() = "${scene.hijri.dayText} ${scene.hijri.month}"

    /** The left side of something [wide] that stands [inset] from the side its line starts or ends at. */
    fun startX(inset: Float, wide: Float) = if (scene.rtl) width - inset - wide else inset
    fun endX(inset: Float, wide: Float) = if (scene.rtl) inset else width - inset - wide

    fun put(words: Words, x: Float, base: Float) = canvas.drawText(words.text, x, base, words.paint)
    fun atStart(words: Words, inset: Float, top: Float) = put(words, startX(inset, words.width), top + words.baseline)
    fun atEnd(words: Words, inset: Float, top: Float) = put(words, endX(inset, words.width), top + words.baseline)
    fun centred(words: Words, x: Float, top: Float) = put(words, x - words.width / 2, top + words.baseline)

    // ---- Times and timers

    /** A time with its AM or PM small beside it, on one baseline. */
    inner class Time(private val digits: Words, private val marker: Words?) {
        private val gap = digits.paint.textSize * 0.18f
        val width = digits.width + (marker?.let { gap + it.width } ?: 0f)
        val height = digits.height
        val baseline = digits.baseline

        fun atStart(inset: Float, top: Float) = put(startX(inset, width), top + baseline)
        fun atEnd(inset: Float, top: Float) = put(endX(inset, width), top + baseline)
        fun centred(x: Float, top: Float) = put(x - width / 2, top + baseline)

        fun put(x: Float, base: Float) {
            put(digits, if (scene.rtl) x + width - digits.width else x, base)
            marker?.let { put(it, if (scene.rtl) x else x + width - it.width, base) }
        }
    }

    fun time(clock: ClockText, size: Float, weight: Int, room: Float = Float.MAX_VALUE, colour: Int = ink.text): Time {
        val at = { size: Float ->
            val marker = clock.suffix.takeIf { it.isNotEmpty() }
            Time(
                text(clock.digits, size, weight, colour = colour),
                marker?.let { text(it, size * 0.52f, 400, 0.9f, colour = colour) },
            )
        }
        val time = at(size)
        return if (time.width <= room) time else at(size * room / time.width)
    }

    /**
     * A running timer. Where it can't run, the next prayer's own time stands
     * in its place.
     */
    inner class Ticking(private val timer: Timer, size: Float, private val weight: Int, room: Float = Float.MAX_VALUE) {
        private val minutes: Words
        private val seconds: Words?

        init {
            val at = { size: Float ->
                if (!countdown.runs) {
                    text(scene.next.clock.digits, size, weight) to null
                } else {
                    text(digits(timer.minutes(now)), size, weight) to text(digits(timer.seconds(now)), size, weight, figures = "tnum")
                }
            }
            val full = at(size)
            val wide = full.first.width + (full.second?.width ?: 0f)
            val (first, second) = if (wide <= room) full else at(size * room / wide)
            minutes = first
            seconds = second
        }

        val width = minutes.width + (seconds?.width ?: 0f)
        val height = minutes.height
        val baseline = minutes.baseline

        fun put(x: Float, base: Float) {
            val phonesOwn = countdown == Countdown.LIVE && !CAN_TURN
            if (!phonesOwn) put(minutes, x, base)
            if (seconds == null) return
            if (countdown == Countdown.DRAWN) return put(seconds, x + minutes.width, base)
            // The turning digits can't have a shadow, so theirs is drawn here.
            shadow?.let { (spread, dark) ->
                val blurred = TextPaint(seconds.paint).apply {
                    clearShadowLayer()
                    color = dark
                    maskFilter = BlurMaskFilter(spread, BlurMaskFilter.Blur.NORMAL)
                }
                canvas.drawText(seconds.text, x + minutes.width, base + 1f, blurred)
            }
            timerPlace = TimerPlace(timer, x, x + minutes.width, seconds.width, base, minutes.paint.textSize, weight)
        }
    }

    /** A timer of an hour or more has more digits, so it is drawn smaller. */
    val isLong = scene.timer.minutes(now).length > 3

    /** The timer with one short word beside it: "20:14 ago", "1:06:46 left". */
    inner class Told(size: Float, room: Float = Float.MAX_VALUE) {
        private val word = text(if (scene.timer.since) words.ago else words.left, size * 0.58f, 400, 0.9f)
        private val gap = size * 0.25f
        private val timer = Ticking(scene.timer, size, 500, room - gap - word.width)
        val width = timer.width + gap + word.width
        val height = timer.height

        // The timer is on the left in both languages: Arabic reads the word first.
        fun put(x: Float, top: Float) {
            timer.put(x, top + timer.baseline)
            put(word, x + timer.width + gap, top + timer.baseline)
        }

        fun atStart(inset: Float, top: Float) = put(startX(inset, width), top)
        fun atEnd(inset: Float, top: Float) = put(endX(inset, width), top)
    }

    fun told(size: Float, room: Float = Float.MAX_VALUE) = if (times) Told(size, room) else null

    fun digits(number: String) = localDigits(number, scene.locale)

    // ---- Shapes

    /** How far it is between the two prayers, as a line that fills from where the language starts. */
    fun bar(inset: Float, middle: Float, thick: Float = 5f) {
        val round = thick / 2
        val (left, right) = inset to width - inset
        canvas.drawRoundRect(left, middle - round, right, middle + round, round, round, plain(track))
        val full = max(thick, (right - left) * scene.ring)
        val from = if (scene.rtl) right - full else left
        canvas.drawRoundRect(from, middle - round, from + full, middle + round, round, round, plain(ink.mark))
    }

    /** The part of a line or ring still to come. */
    val track get() = faded(ink.text, if (ink.isDark) 0.16f else 0.3f)

    fun plain(colour: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = colour }

    fun stroke(colour: Int, thick: Float) = plain(colour).apply {
        style = Paint.Style.STROKE
        strokeWidth = thick
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }

    companion object {
        const val TEXT_LEADING = 1.25f
        const val BOLD = 600
        private const val NAME_EDGE = 14f
    }
}

/** The app's own fonts, read once and kept. */
internal class WidgetFonts(private val context: Context) {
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

internal fun fonts(context: Context): WidgetFonts =
    loadedFonts ?: WidgetFonts(context.applicationContext).also { loadedFonts = it }
