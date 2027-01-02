package com.mesharialsadoun.prayer_times.widget

import android.graphics.drawable.Drawable
import com.mesharialsadoun.prayer_times.R
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Companion.BOLD
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Ticking
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Words
import kotlin.math.max

// The first six widgets, as they have always been laid out: light words on a
// teal card, with the next prayer on a light pill.

private const val PILL = 0xFFD9F2EE.toInt()
private const val ON_PILL = 0xFF0F2321.toInt()
private const val PANEL = 0x1FFFFFFF
private const val CLOCK_SQUARE = 0x2EFFFFFF
private const val ICON = 0xFF8FD3C8.toInt()
private const val QUIET = 0.7f

/** By a prayer's place among the six. */
private val ICONS = intArrayOf(
    R.drawable.ic_prayer_fajr,
    R.drawable.ic_prayer_sunrise,
    R.drawable.ic_prayer_dhuhr,
    R.drawable.ic_prayer_asr,
    R.drawable.ic_prayer_maghrib,
    R.drawable.ic_prayer_isha,
)

/** Arabic words, and even more its digits, look small beside English ones of the same size. */
private val WidgetPen.wordSize get() = if (arabic) 1.14f else 1f
private val WidgetPen.timeSize get() = if (arabic) 1.22f else 1f

/** A time as it stands in a column: in Arabic only the number, so that it is in the middle. */
private fun WidgetPen.inColumn(clock: ClockText) = columnClock(clock, scene.locale)

private fun WidgetPen.box(x: Float, y: Float, wide: Float, high: Float, round: Float, colour: Int) =
    canvas.drawRoundRect(x, y, x + wide, y + high, round, round, plain(colour))

/** That the user moved the times, in a thin box; returns its width with the space after it. */
private fun WidgetPen.mark(inset: Float, middle: Float): Float {
    if (scene.mark.isEmpty()) return 0f
    val words = text(scene.mark, 10f, room = width * 0.3f)
    val wide = words.width + 10f
    val x = startX(inset, wide)
    canvas.drawRoundRect(x, middle - 8f, x + wide, middle + 8f, 6f, 6f, stroke(faded(ink.text, QUIET), 1f))
    put(words, x + 5f, middle - words.height / 2 + words.baseline)
    return wide + 6f
}

/** [lines] one under another in the middle of the card, [gap] apart; each is given the middle of its own height. */
private fun WidgetPen.stacked(gap: Float, vararg lines: Pair<Float, (Float) -> Unit>) {
    var top = (height - lines.sumOf { it.first.toDouble() }.toFloat() - gap * (lines.size - 1)) / 2
    for ((high, draw) in lines) {
        draw(top + high / 2)
        top += high + gap
    }
}

/** The middle one of several things in a row, and where the row starts when it is centred. */
private fun WidgetPen.centredRow(wide: Float) = (width - wide) / 2

internal fun WidgetPen.mini() {
    val room = width - 28f
    val clock = text(scene.clock.digits, 11.5f * wordSize, alpha = QUIET)
    val name = name(scene.next.name, if (arabic) 15f else 12.5f, room, weight = 400)
    val time = time(scene.next.clock, 20f * timeSize, BOLD, room)
    stacked(
        if (arabic) 0f else 1f,
        clock.height to { middle ->
            val marked = if (scene.mark.isEmpty()) 0f else text(scene.mark, 10f, room = width * 0.3f).width + 16f
            val start = centredRow(marked + clock.width)
            mark(start, middle)
            clock(clock, startX(start + marked, clock.width), middle)
        },
        name.height * 0.8f to { middle -> centred(name, width / 2, middle - name.height * if (arabic) 0.56f else 0.5f) },
        time.height to { middle -> time.centred(width / 2, middle - time.height / 2) },
    )
}

/** The time now: drawn while it can be drawn again each minute, and otherwise the phone's own clock. */
private fun WidgetPen.clock(words: Words, x: Float, middle: Float) {
    if (countdown == Countdown.NONE) {
        val size = words.paint.textSize
        clockPlace = ClockPlace(x - size, x + words.width + size, middle - size * 0.6f, size)
    } else {
        put(words, x, middle - words.height / 2 + words.baseline)
    }
}

internal fun WidgetPen.dateLocation() {
    val inset = 6f
    val name = name(scene.next.name, if (arabic) 14f else 13f, colour = ON_PILL)
    val time = time(scene.next.clock, 16f * timeSize, BOLD, colour = ON_PILL)
    val wide = max(name.width, time.width) + 26f
    val pill = endX(inset, wide)
    box(pill, inset, wide, height - 2 * inset, 12f, PILL)
    val top = (height - name.height - time.height) / 2
    centred(name, pill + wide / 2, top - if (arabic) 3f else 0f)
    time.centred(pill + wide / 2, top + name.height)

    val timer = Ticking(scene.countdown, 17f * timeSize, 500).takeIf { countdown.runs }
    timer?.let { it.put(endX(inset + wide + 10f, it.width), (height - it.height) / 2 + it.baseline) }
    val room = width - 16f - inset - wide - 20f - (timer?.width ?: 0f)
    val date = text("${scene.date} · ${scene.shortHijri}", 14f * wordSize, room = room)
    val place = text(scene.place, 13f * wordSize, alpha = QUIET, room = room)
    val start = (height - date.height - place.height) / 2
    atStart(date, 16f, start)
    atStart(place, 16f, start + date.height)
}

/** The six times in a row with the next on the pill; [icons] stand between the names and the times. */
private fun WidgetPen.pillColumns(inset: Float, top: Float, high: Float, icons: Boolean) {
    val cells = scene.cells.withIndex().filter { it.value != null }
    val shown = cells.mapNotNull { it.value }
    val column = (width - 2 * inset) / max(1, cells.size)
    val nameSize = shared(shown.map { it.name }, 12f * wordSize, room = column - 4f)
    val timeSize = shared(shown.map { inColumn(it.clock).run { "$digits$suffix" } }, 14f * timeSize, room = column - 4f)
    val iconSize = if (icons) 20f else 0f
    val words = (nameSize + timeSize) * WidgetPen.TEXT_LEADING + iconSize
    cells.forEachIndexed { index, (slot, cell) ->
        if (cell == null) return@forEachIndexed
        val left = startX(inset + column * index, column)
        val x = left + column / 2
        if (cell.isNext) box(left, top, column, high, 12f, PILL)
        val colour = if (cell.isNext) ON_PILL else ink.text
        val weight = if (cell.isNext) BOLD else 400
        var line = top + (high - words) / 2
        val name = text(cell.name, nameSize, weight, colour = colour)
        centred(name, x, line)
        line += name.height
        if (icons) {
            icon(slot, x - iconSize / 2, line, iconSize, if (cell.isNext) ON_PILL else ICON)
            line += iconSize
        }
        time(inColumn(cell.clock), timeSize, weight, column - 4f, colour).centred(x, line)
    }
}

private fun WidgetPen.icon(slot: Int, x: Float, y: Float, size: Float, colour: Int) {
    val icon: Drawable = context.getDrawable(ICONS[slot])?.mutate() ?: return
    icon.setTint(colour)
    icon.setBounds(0, 0, size.toInt(), size.toInt())
    canvas.save()
    canvas.translate(x, y)
    icon.draw(canvas)
    canvas.restore()
}

internal fun WidgetPen.prayerStrip() {
    val inset = 5f
    val marked = scene.mark.isNotEmpty()
    // The icons make room for the mark, as they always have.
    if (marked) mark(centredRow(text(scene.mark, 10f, room = width * 0.3f).width + 10f), 15f)
    val top = if (marked) 26f else inset
    pillColumns(inset, top, height - inset - top, icons = !marked)
}

internal fun WidgetPen.fullHorizontal() {
    val side = 14f
    val date = text(scene.date, 15f * wordSize, BOLD, room = width * 0.5f)
    atStart(date, side, 12f)
    atEnd(text(scene.shortHijri, 14f * wordSize, alpha = QUIET, room = width * 0.4f), side, 12f)

    val middle = 12f + date.height + 16f
    val timer = Ticking(scene.countdown, 17f * timeSize, 500).takeIf { countdown.runs }
    timer?.let { it.put(endX(side, it.width), middle - it.height / 2 + it.baseline) }
    val name = text(scene.next.name, 14f * wordSize, 500)
    val before = timer?.let { it.width + 8f } ?: 0f
    atEnd(name, side + before, middle - name.height / 2)
    val place = text(scene.place, 13f * wordSize, alpha = QUIET, room = width - 2 * side - before - name.width - 12f)
    atStart(place, side, middle - place.height / 2)

    val top = middle + 20f
    box(10f, top, width - 20f, height - 10f - top, 14f, PANEL)
    pillColumns(13f, top + 3f, height - 16f - top, icons = false)
}

internal fun WidgetPen.digitalClock() {
    val (hours, minutes) = scene.clock.digits.split(":").let { it.first() to it.last() }
    val marker = text(scene.clock.suffix, 13f * wordSize, alpha = QUIET)
    val size = 38f * timeSize
    val (wide, high, gap) = Triple(76f, 62f, 8f)
    // The clock reads from the left in Arabic too, as times do.
    val after = if (scene.clock.suffix.isEmpty()) 0f else 6f + marker.width
    val left = centredRow(2 * wide + gap + after) + if (scene.rtl) after else 0f
    val dates = text("${scene.date} · ${scene.shortHijri}", 13f * wordSize, alpha = QUIET, room = width - 24f)
    val next = text(scene.next.name, 14f * wordSize, 500)
    val time = time(scene.next.clock, 14f * timeSize, 500)
    val timer = Ticking(scene.countdown, 14f * timeSize, 400).takeIf { countdown.runs }
    stacked(
        7f,
        high to { middle ->
            val top = middle - high / 2
            if (countdown == Countdown.NONE) {
                box(left, top, 2 * wide + gap, high, 22f, CLOCK_SQUARE)
                clockPlace = ClockPlace(left, left + 2 * wide + gap, middle - size * 0.6f, size)
            } else {
                for ((digits, x) in listOf(hours to left, minutes to left + wide + gap)) {
                    box(x, top, wide, high, 22f, CLOCK_SQUARE)
                    val words = text(digits, size, BOLD)
                    centred(words, x + wide / 2, middle - words.height / 2)
                }
            }
            put(marker, if (scene.rtl) left - 6f - marker.width else left + 2 * wide + gap + 6f, middle + marker.baseline / 2)
        },
        dates.height to { middle -> centred(dates, width / 2, middle - dates.height / 2) },
        time.height to { middle ->
            val marked = if (scene.mark.isEmpty()) 0f else text(scene.mark, 10f, room = width * 0.3f).width + 16f
            val (one, two) = next.width + 6f to time.width + 10f
            var at = centredRow(marked + one + time.width + (timer?.let { 10f + it.width } ?: 0f))
            at += mark(at, middle)
            atStart(next, at, middle - next.height / 2)
            time.atStart(at + one, middle - time.height / 2)
            timer?.let { it.put(startX(at + one + two, it.width), middle - it.height / 2 + it.baseline) }
        },
    )
}

internal fun WidgetPen.fullVertical() {
    val side = 15f
    val room = width - 2 * side
    var top = 12f
    for (line in listOf(
        text(scene.date, 16f * wordSize, BOLD, room = room),
        text(scene.shortHijri, 13f * wordSize, alpha = QUIET, room = room),
        text(scene.place, 13f * wordSize, alpha = QUIET, room = room),
    )) {
        atStart(line, side, top)
        top += line.height
    }
    top += 7f
    box(12f, top, width - 24f, height - 12f - top, 14f, PANEL)
    val shown = scene.cells.filterNotNull()
    val row = (height - 20f - top) / max(1, shown.size)
    shown.forEachIndexed { index, cell ->
        val y = top + 4f + row * index
        if (cell.isNext) box(16f, y, width - 32f, row, 12f, PILL)
        val colour = if (cell.isNext) ON_PILL else ink.text
        val weight = if (cell.isNext) BOLD else 400
        val name = text(cell.name, 14f * wordSize, weight, colour = colour)
        val time = time(cell.clock, 14f * timeSize, weight, colour = colour)
        atStart(name, 27f, y + (row - name.height) / 2)
        time.atEnd(27f, y + (row - time.height) / 2)
    }
}
