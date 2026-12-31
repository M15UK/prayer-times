package com.mesharialsadoun.prayer_times.widget

/**
 * How a painting sits behind a widget: [zoom] times closer than its whole
 * width, the card's top edge [top] of the way down it, and [left] of the way
 * across. [shade], [middle] and [foot] are how strongly its deepest colour
 * lies over it at the top, just below the middle and at the bottom.
 */
class Crop(
    val top: Float,
    val shade: Float,
    val foot: Float,
    val middle: Float = shade / 2,
    val zoom: Float = 1f,
    val left: Float = 0.5f,
)

/**
 * The widgets drawn as one picture, in the app's own fonts and on its
 * paintings (WidgetArt.kt). [key] and the size it is designed at (dp) are
 * the same in lib/data/widget_looks.dart.
 */
enum class DrawnWidget(
    val key: String,
    val provider: Class<out ArtWidget>,
    val width: Float,
    val height: Float,
    val crop: Crop,
) {
    DAY("day", DayWidget::class.java, 356f, 208f, Crop(top = 0.432f, shade = 0.36f, foot = 0.62f)),
    SUN("sun", SunPathWidget::class.java, 356f, 184f, Crop(top = 0.372f, shade = 0.34f, foot = 0.66f)),
    STRIP("strip", SixTimesWidget::class.java, 356f, 84f, Crop(top = 0.432f, shade = 0.62f, foot = 0.70f, middle = 0.65f)),
    SLIM("slim", SlimWidget::class.java, 356f, 76f, Crop(top = 0.425f, shade = 0.50f, foot = 0.60f, middle = 0.50f)),
    NEXT(
        "next",
        NextPrayerWidget::class.java,
        170f,
        170f,
        Crop(top = 0.352f, shade = 0.38f, foot = 0.30f, zoom = 1.5f, left = 0.8f),
    ),
    RING("ring", RingWidget::class.java, 170f, 170f, Crop(top = 0.13f, shade = 0.34f, foot = 0.40f)),
    HIJRI_DAY("hijriDay", HijriDayWidget::class.java, 170f, 170f, Crop(top = 0.10f, shade = 0.22f, foot = 0.42f)),
    RAMADAN(
        "ramadan",
        RamadanWidget::class.java,
        170f,
        170f,
        Crop(top = 0.40f, shade = 0.10f, foot = 0.30f, zoom = 1.5f, left = 0.8f),
    ),
    LIST(
        "list",
        DayListWidget::class.java,
        170f,
        356f,
        Crop(top = 0.43f, shade = 0.36f, foot = 0.72f, zoom = 1.75f, left = 0.8f),
    ),
    HIJRI_MONTH("hijriMonth", HijriMonthWidget::class.java, 356f, 330f, Crop(top = 0.06f, shade = 0.26f, foot = 0.46f)),
    ;

    /** Shows how far the day has got, so it must be drawn again between prayers. */
    val moves get() = this == SUN || this == RING
}

/** What a screen reader says for [widget]: what its picture shows, in the app's words. */
fun spoken(widget: DrawnWidget, scene: Scene): String {
    val timed = { cell: Cell -> "${cell.name} ${cell.clock.digits} ${cell.clock.suffix}".trim() }
    val hijri = with(scene.hijri) { "$dayText $month $year" }
    val next = timed(scene.next)
    return when (widget) {
        DrawnWidget.NEXT, DrawnWidget.RING -> listOf(next)
        DrawnWidget.RAMADAN -> listOf("${scene.ramadan.title} ${scene.ramadan.detail}")
        DrawnWidget.HIJRI_DAY -> listOf(hijri, scene.longDate)
        DrawnWidget.HIJRI_MONTH -> listOf(hijri, next)
        DrawnWidget.SLIM -> listOf(next, hijri, scene.place)
        DrawnWidget.STRIP, DrawnWidget.SUN -> listOf(next) + scene.cells.filterNotNull().map(timed)
        DrawnWidget.DAY, DrawnWidget.LIST -> listOf(next, hijri, scene.place) + scene.cells.filterNotNull().map(timed)
    }.joinToString(". ")
}
