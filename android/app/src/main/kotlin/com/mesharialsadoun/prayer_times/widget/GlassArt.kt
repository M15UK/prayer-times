package com.mesharialsadoun.prayer_times.widget

import android.graphics.RectF
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Companion.BOLD
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Ticking
import com.mesharialsadoun.prayer_times.widget.WidgetPen.Words
import kotlin.math.max
import kotlin.math.min

// The glass widgets, for the home screen and Samsung's lock screen: words
// that say what the timer counts, the timer large under them, and below it a
// line between the two prayers and the adhan's time, or all six times.

/** Arabic's small words are a little larger than the English ones. */
private val WidgetPen.small get() = if (arabic) 1.06f else 1f

/** "Since Maghrib" from the side the language starts at, on the line [base]. */
private fun WidgetPen.heading(size: Float, nameSize: Float, inset: Float, base: Float, room: Float) {
    val label = text(if (scene.timer.since) words.since else words.until, size * small, 400, 0.95f).takeIf { times }
    val before = label?.let { it.width + nameSize * 0.4f } ?: 0f
    label?.let { put(it, startX(inset, it.width), base) }
    val name = name(main.name, nameSize, room - before)
    put(name, startX(inset + before, name.width), base)
}

private fun WidgetPen.hero(size: Float, weight: Int, inset: Float, base: Float, room: Float) {
    val timer = Ticking(scene.timer, size, weight, room)
    timer.put(startX(inset, timer.width), base)
}

/**
 * The prayer, its timer and one short word, in a ring that is open where the
 * word stands. Designed [designed] across, with the ring [radius] and [thick];
 * it keeps its size when the words are made smaller.
 */
private fun WidgetPen.ringed(designed: Float, radius: Float, thick: Float, nameSize: Float, timerSize: Float, longSize: Float, wordSize: Float) {
    val (x, y) = width / 2 to height / 2
    val side = min(width, height)
    val grown = side / designed
    val circle = RectF(x - radius * grown, y - radius * grown, x + radius * grown, y + radius * grown)
    val open = 360 * RING_GAP
    val line = stroke(track, thick * grown)
    canvas.drawArc(circle, 90 + open / 2, 360 - open, false, line)
    line.color = ink.mark
    canvas.drawArc(circle, 90 + open / 2, (360 - open) * max(0.004f, scene.ring), false, line)

    val down = { share: Float -> y + (share - 0.5f) * side }
    val middle = { words: Words, share: Float, drop: Float ->
        put(words, x - words.width / 2, down(share) + words.paint.textSize * drop)
    }
    middle(name(main.name, nameSize, room = side * 0.66f), if (arabic) 0.295f else 0.345f, 0.38f)
    val size = if (times && isLong) longSize else timerSize
    val timer = Ticking(scene.timer, size, BOLD, room = side * 0.68f)
    timer.put(x - timer.width / 2, down(if (arabic) 0.6f else 0.58f) + size * 0.345f)
    val word = if (!times) words.adhan else if (scene.timer.since) words.ago else words.left
    middle(text(word, wordSize * small, room = side * 0.42f), if (arabic) 0.83f else 0.85f, 0.36f)
}

/** The share of the ring left open at the bottom. */
private const val RING_GAP = 0.27f

internal fun WidgetPen.glassSmall() = ringed(82f, 35f, 4f, if (arabic) 14f else 13f, 20f, 15.5f, 12f)

internal fun WidgetPen.lockSmall() = ringed(61f, 26.8f, 3.2f, if (arabic) 10.5f else 10f, 15f, 11.5f, 10f)

internal fun WidgetPen.glassWide() {
    val (side, room) = 19f to width - 38f
    val lower = (height - DrawnWidget.GLASS_WIDE.height) / 2
    heading(13.5f, 15f, side, lower + if (arabic) 33.5f else 26.6f, room)
    hero(31f, 500, side, lower + if (arabic) 67f else 63.6f, room)
}

internal fun WidgetPen.lockWide() {
    val (side, room) = 16f to width - 32f
    val lower = (height - DrawnWidget.LOCK_WIDE.height) / 2
    heading(12.5f, 13.5f, side, lower + if (arabic) 26f else 20.4f, room)
    hero(24f, BOLD, side, lower + if (arabic) 50.7f else 48.9f, room)
}

internal fun WidgetPen.glass() {
    val (side, room) = 20f to width - 40f
    // With nothing under them, the words stand in the middle.
    val lower = if (listOf(Part.LINE, Part.TIME, Part.DATE).none(::shows)) height * 0.17f else 0f
    heading(15f, 18f, side, lower + if (arabic) 46f else 36.6f, room)
    val size = if (times && isLong) 37f else 46f
    hero(size, 500, side, lower + (if (arabic) 61.6f else 54f) + 0.87f * size, room)
    foot(side)
}

/** At the bottom: the line between the prayers, over the adhan's time and the date. */
private fun WidgetPen.foot(side: Float, adhan: Boolean = shows(Part.TIME) && times, date: Boolean = shows(Part.DATE)) {
    val base = height - 22.5f
    if (shows(Part.LINE)) bar(side, if (adhan || date) height - 53f else height - 27f)
    var before = 0f
    if (adhan) {
        val label = text(words.adhan, 14f * small)
        val time = text(main.clock.digits, 16f, BOLD)
        put(label, startX(side, label.width), base)
        put(time, startX(side + label.width + 6f, time.width), base)
        before = label.width + 6f + time.width + 10f
    }
    if (!date) return
    val words = text(hijriDate(), 13f * small, 400, 0.9f, room = width - 2 * side - before)
    put(words, if (adhan) endX(side, words.width) else startX(side, words.width), base)
}

internal fun WidgetPen.glassDay() {
    val side = 24f
    // A line over the six times needs its own room.
    val crowded = shows(Part.LINE) && shows(Part.TIMES)
    val base = (if (arabic) 40.5f else 37.4f) - if (crowded) 5f else 0f
    val corner = listOfNotNull(
        hijriDate().takeIf { shows(Part.DATE) },
        scene.place.takeIf { shows(Part.PLACE) },
    ).map { text(it, 13f * small, 400, 0.9f, room = width * 0.36f) }
    corner.forEachIndexed { line, words -> put(words, endX(side, words.width), base + 20f * line) }

    val room = width - 2 * side - (corner.maxOfOrNull { it.width + 16f } ?: 0f)
    heading(15f, 18f, side, base, room)
    if (crowded) hero(30f, 500, side, if (arabic) 71f else 69f, room) else hero(36f, 500, side, if (arabic) 82f else 80.6f, room)
    if (!shows(Part.TIMES)) return foot(side, adhan = times, date = false)
    if (crowded) bar(side, height - 92f, thick = 4f)
    glassTimes()
}

/** The six times in a row: those gone by are dimmer, and the one the timer names is in a light box. */
private fun WidgetPen.glassTimes() {
    val cells = scene.cells.filterNotNull()
    val (side, box) = 16f to 53f
    val step = (width - 2 * side - box) / max(1, cells.size - 1)
    val nameSize = shared(cells.map { it.name }, if (arabic) 12.7f else 11.5f, room = box - 2f)
    val timeSize = shared(cells.map { it.clock.digits }, if (arabic) 15f else 14f, room = box - 6f)
    cells.forEachIndexed { index, cell ->
        val across = side + box / 2 + step * index
        val x = if (scene.rtl) width - across else across
        val named = isMain(cell)
        if (named) {
            val light = faded(ink.text, if (ink.isDark) 0.12f else 0.24f)
            canvas.drawRoundRect(x - box / 2, height - 80f, x + box / 2, height - 16f, 14f, 14f, plain(light))
        }
        val alpha = if (cell.isPast && !named) 0.8f else 1f
        val name = text(cell.name, nameSize, if (named) BOLD else 400, alpha)
        val time = text(cell.clock.digits, timeSize, if (named) BOLD else 500, alpha)
        put(name, x - name.width / 2, height - 56f)
        put(time, x - time.width / 2, height - 28f)
    }
}
