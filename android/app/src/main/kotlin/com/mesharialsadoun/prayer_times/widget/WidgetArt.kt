package com.mesharialsadoun.prayer_times.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.Path
import android.graphics.RectF
import android.os.Build
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Companion.BOLD
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Companion.TEXT_LEADING
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Words
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

// Draws a whole widget as one picture, and here are the ten that started on
// the app's paintings. All sizes are in the design's own dp.

/** A widget's picture, and where the phone's own timer or clock stands on it, if it has one. */
internal class Drawn(
    val picture: Bitmap,
    /** How many dp of the screen one of the design's is. */
    val scale: Float,
    val timer: TimerPlace?,
    val clock: ClockPlace?,
)

/**
 * [widget] at [width] by [height] dp, with [pxPerDp] pixels to each. [wall]
 * is the colour its glass must be drawn over, or null where the home screen
 * shows the glass itself.
 */
internal fun drawWidget(
    context: Context,
    widget: DrawnWidget,
    scene: Scene,
    setup: Setup,
    width: Float,
    height: Float,
    pxPerDp: Float,
    countdown: Countdown,
    now: Long,
    wall: Int?,
): Drawn {
    val fit = fit(width, height, widget.width, widget.height, setup.size)
    val scale = pxPerDp * fit.scale
    val picture = Bitmap.createBitmap(
        max(1, (width * pxPerDp).roundToInt()),
        max(1, (height * pxPerDp).roundToInt()),
        Bitmap.Config.ARGB_8888,
    )
    val canvas = Canvas(picture).apply { scale(scale, scale) }
    val pen = WidgetPen(context, canvas, fit.width, fit.height, scene, setup, countdown, now)
    val corner = when {
        widget == DrawnWidget.MINI -> height
        widget.isFirst -> FIRST_CORNER
        // The home screen rounds its own glass, and the edge must follow it.
        setup.look is Look.Glass && wall == null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S ->
            context.resources.run { getDimension(android.R.dimen.system_app_widget_background_radius) / displayMetrics.density }
        else -> CORNER
    }
    pen.card(widget, corner / fit.scale, line = GLASS_LINE / fit.scale, pixels = picture.width, wall)
    pen.draw(widget)
    return Drawn(picture, fit.scale, pen.timerPlace, pen.clockPlace)
}

private const val FIRST_CORNER = 16f
private const val GLASS_LINE = 1.4f
private const val PATH_STEPS = 240
private const val LIST_ROW = 37f
private const val NAVY = 0xFF16213A.toInt()
private const val WHITE_INK = 0xFFFFFFFF.toInt()

private fun WidgetPen.draw(widget: DrawnWidget) = when (widget) {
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
    DrawnWidget.GLASS_SMALL -> glassSmall()
    DrawnWidget.GLASS_WIDE -> glassWide()
    DrawnWidget.GLASS -> glass()
    DrawnWidget.GLASS_DAY -> glassDay()
    DrawnWidget.LOCK_SMALL -> lockSmall()
    DrawnWidget.LOCK_WIDE -> lockWide()
    DrawnWidget.MINI -> mini()
    DrawnWidget.DATE_LOCATION -> dateLocation()
    DrawnWidget.PRAYER_STRIP -> prayerStrip()
    DrawnWidget.FULL_HORIZONTAL -> fullHorizontal()
    DrawnWidget.DIGITAL_CLOCK -> digitalClock()
    DrawnWidget.FULL_VERTICAL -> fullVertical()
}

private fun WidgetPen.day() {
    val side = 22f
    val corner = Corner(this, 15f, 450, timerSize = 21f)
    val name = title(main.name, if (pictured) 46f else 54f, room = width - 3 * side - max(corner.width, 80f))
    corner.draw(side, top = 24f)
    val top = clear(name, 12f)
    atStart(name, side, top)
    val time = time(main.clock, if (pictured) 28f else 34f, 350)
    time.atStart(side, top + name.height)

    val over = top + name.height + time.height
    val under = if (shows(Part.TIMES)) sixTimes(12f) { height - 14f - it } else height - 14f - 24f
    // Without the six, the prayer after the one just begun still has to show.
    val isLast = !shows(Part.TIMES) && main == scene.next
    if (shows(Part.LINE)) bar(side, if (isLast) height - 27f else (over + under) / 2)
    if (shows(Part.TIMES) || isLast) return
    val after = text(scene.next.name, 15f, 400, 0.9f)
    atStart(after, side, under)
    time(scene.next.clock, 16f, BOLD).atStart(side + after.width + 7f, under)
}

private fun WidgetPen.strip() {
    sixTimes(12f) { (height - it) / 2 }
}

private fun WidgetPen.slim() {
    val side = 22f
    val corner = Corner(this, 14f, 500, timerSize = 18f)
    corner.draw(side, top = (height - corner.height) / 2)
    val time = time(main.clock, 27f, 400)
    val name = title(main.name, 33f, room = width - 2 * side - 28f - time.width - max(corner.width, 80f), leading = 1.2f)
    atStart(name, side, clear(name, (height - name.height) / 2))
    time.atStart(side + name.width + 14f, (height - time.height) / 2)
}

/** The end corner's lines, those the user wants: the date, the timer, and the place. */
private class Corner(private val pen: WidgetPen, size: Float, weight: Int, timerSize: Float) {
    private val room = pen.width * 0.36f
    private val date = pen.hijriDate().takeIf { pen.shows(Part.DATE) }?.let { pen.text(it, size, weight, room = room) }
    private val timer = pen.told(timerSize, room)
    private val place = pen.scene.place.takeIf { pen.shows(Part.PLACE) }?.let { pen.text(it, 13f, 400, 0.85f, room = room) }
    val width = maxOf(date?.width ?: 0f, timer?.width ?: 0f, place?.width ?: 0f)
    val height = (date?.height ?: 0f) + (timer?.height ?: 0f) + (place?.height ?: 0f)

    fun draw(side: Float, top: Float) {
        date?.let { pen.atEnd(it, side, top) }
        val under = top + (date?.height ?: 0f)
        timer?.atEnd(side, under)
        place?.let { pen.atEnd(it, side, under + (timer?.height ?: 0f)) }
    }
}

private fun WidgetPen.next() {
    val room = width - 36f
    val name = title(main.name, if (arabic) 36f else 38f, room)
    val top = clear(name, if (arabic) 16f else 12f)
    atStart(name, 18f, top)
    val told = told(26f, room)
    told?.atStart(18f, height - 14f - told.height)
    if (!shows(Part.TIME)) return
    val time = time(main.clock, if (told != null) 20f else if (pictured) 25f else 32f, 350, room)
    time.atStart(18f, if (onCard && told == null) height - 14f - time.height else top + name.height)
}

private fun WidgetPen.ramadan() {
    val name = title(scene.ramadan.title, 34f, room = width - 36f)
    atStart(name, 18f, 12f)
    val detail = text(scene.ramadan.detail, if (pictured) 19f else 22f, room = width - 36f)
    atStart(detail, 18f, if (onCard) height - 14f - detail.height else 12f + name.height)
}

private fun WidgetPen.hijriDay() {
    val number = text(scene.hijri.dayText, 66f, 300, leading = 1.15f)
    atStart(number, 18f, 10f)
    val month = title(scene.hijri.month, if (arabic) 28f else 30f, room = width - 36f, leading = 1.15f)
    atStart(month, 18f, 10f + number.height)
    if (!shows(Part.DATE)) return
    val date = text(scene.longDate, if (arabic) 13f else 12.5f, 400, 0.9f, room = width - 36f)
    atStart(date, 18f, height - 14f - date.height)
}

private fun WidgetPen.ring() {
    val radius = min(width, height) / 2 - 18f
    val circle = RectF(width / 2 - radius, height / 2 - radius, width / 2 + radius, height / 2 + radius)
    canvas.drawOval(circle, stroke(faded(ink.text, if (ink.isDark) 0.12f else 0.22f), 7f))
    canvas.drawArc(circle, -90f, (if (scene.rtl) -360f else 360f) * scene.ring, false, stroke(ink.mark, 7f))
    val room = 2 * radius - 28f
    val name = title(main.name, if (arabic) 27f else 25f, room)
    val told = told(22f, room)
    val time = time(main.clock, if (told == null) 21f else 15f, 450, room).takeIf { shows(Part.TIME) }
    var top = (height - name.height - (told?.height ?: 0f) - (time?.height ?: 0f)) / 2
    centred(name, width / 2, top)
    top += name.height
    told?.let {
        it.put(width / 2 - it.width / 2, top)
        top += it.height
    }
    time?.centred(width / 2, top)
}

private fun WidgetPen.list() {
    val side = 18f
    val room = width - 2 * side
    var top = 14f
    if (shows(Part.DATE)) top += listDate(side, room, top)
    if (shows(Part.PLACE)) {
        val place = text(scene.place, 13f, 400, 0.85f, room = room)
        atStart(place, side, top)
        top += place.height
    }
    if (times) {
        val words = text(words.of(scene.timer), 13f, 400, 0.9f, room = room)
        val timer = Ticking(scene.timer, 23f, 500, room)
        // In the middle of what is left over the six times.
        top += max(0f, height - 14f - LIST_ROW * scene.cells.filterNotNull().size - top - words.height - timer.height) / 2
        atStart(words, side, top)
        timer.put(startX(side, timer.width), top + words.height + timer.baseline)
    }

    val shown = scene.cells.filterNotNull()
    val timeSize = shared(shown.map { it.clock.digits }, if (arabic) 18f else 16f, room = 70f)
    val nameSize = shared(shown.map { it.name }, 15f, room = width - 2 * side - 72f)
    shown.asReversed().forEachIndexed { up, cell ->
        val middle = height - 14f - LIST_ROW * (up + 0.5f)
        val name = cellText(cell, cell.name, nameSize, 0.9f)
        val time = cellText(cell, cell.clock.digits, timeSize, figures = "tnum") // in line with those above
        atStart(name, side, middle - name.height / 2)
        atEnd(time, side, middle - time.height / 2)
    }
}

/** The Hijri date at the head of the list; returns its height. */
private fun WidgetPen.listDate(side: Float, room: Float, top: Float): Float {
    if (!arabic) return title(hijriDate(), 28f, room).also { atStart(it, side, top) }.height
    // The number in the times' own font: the calligraphy's is hard to read.
    val number = text(scene.hijri.dayText, 25f, 350)
    val month = title(scene.hijri.month, 28f, room = room - number.width - 8f)
    atStart(number, side, top + (month.height - number.height) / 2)
    atStart(month, side + number.width + 8f, top)
    return month.height
}

private fun WidgetPen.sunPath() {
    val inset = 12f
    val tall = height / DrawnWidget.SUN.height
    val x = { place: Double ->
        val across = inset + (width - 2 * inset) * (place.toFloat() + 0.5f) / scene.cells.size
        if (scene.rtl) width - across else across
    }
    val y = { place: Double -> (119.5f - 97.5f * sunHeight(place).toFloat()) * tall }
    val line = stroke(faded(ink.text, 0.25f), 1f)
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
    time(scene.next.clock, if (arabic) 21f else 20f, 400, room).centred(width / 2, top + name.height)
    sixTimes(inset, closeUp = false) { height - 12f - it }
}

private fun path(from: Double, to: Double, x: (Double) -> Float, y: (Double) -> Float) = Path().apply {
    moveTo(x(from), y(from))
    for (step in 1..PATH_STEPS) (from + (to - from) * step / PATH_STEPS).let { lineTo(x(it), y(it)) }
}

private fun WidgetPen.hijriMonth() {
    val side = 24f
    val name = text(scene.next.name, 13f, 400, 0.9f, room = width * 0.3f)
    val time = time(scene.next.clock, 18f, 500)
    val next = if (shows(Part.TIME)) max(name.width, time.width) else 0f
    val year = text(scene.hijri.year, 18f, 350)
    val month = title(scene.hijri.month, 34f, room = width - 2 * side - 30f - year.width - next)
    val row = max(month.height, name.height + time.height)
    val middle = 14f + row / 2
    atStart(month, side, middle - month.height / 2)
    atStart(year, side + month.width + 10f, middle - year.height / 2 + 3f)
    if (shows(Part.TIME)) {
        atEnd(name, side, middle - (name.height + time.height) / 2)
        time.atEnd(side, middle + (name.height - time.height) / 2)
    }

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

private fun WidgetPen.monthDay(date: Int, x: Float, centre: Float, circle: Float) {
    val today = date == scene.hijri.day
    if (today) canvas.drawCircle(x, centre, circle, plain(ink.text))
    val number = localDigits(date.toString(), scene.locale)
    val colour = if (ink.isDark) WHITE_INK else NAVY
    val words = if (today) text(number, 17f, 600, colour = colour, shadow = false) else text(number, 17f)
    centred(words, x, centre - words.height / 2)
}

/**
 * The times in columns, their names over them, all in one size; [top] is
 * given their height, and returned. Hidden ones close up, unless they must
 * stay under the sun's path.
 */
private fun WidgetPen.sixTimes(inset: Float, closeUp: Boolean = true, top: (Float) -> Float): Float {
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
    return start
}

private fun WidgetPen.cellText(cell: Cell, words: String, size: Float, alpha: Float = 1f, figures: String = "pnum") =
    if (isMain(cell)) text(words, size, BOLD, colour = ink.next, figures = figures) else text(words, size, 400, alpha, figures = figures)

/** [colour] mixed with [share] of white. */
private fun lighter(colour: Int, share: Float): Int = listOf(16, 8, 0).fold(0xFF shl 24) { mixed, shift ->
    val part = colour shr shift and 0xFF
    mixed or ((part + (0xFF - part) * share).roundToInt() shl shift)
}
