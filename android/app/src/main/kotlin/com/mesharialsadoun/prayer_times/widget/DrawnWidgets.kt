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

/** The valley's sky behind a widget of two columns. */
private val SKY = Crop(top = 0.352f, shade = 0.38f, foot = 0.30f, zoom = 1.5f, left = 0.8f)

/**
 * Every widget, each drawn as one picture in the app's own fonts
 * (WidgetArt.kt). [key], the size it is designed at (dp), the look it starts
 * with and its parts are the same in lib/data/widget_looks.dart.
 */
enum class DrawnWidget(
    val key: String,
    val provider: Class<out ArtWidget>,
    val width: Float,
    val height: Float,
    val crop: Crop = SKY,
    /** What it stands on until the user picks something else. */
    val look: Look = Look.Prayers,
    val keepsItsLook: Boolean = false,
    /** Parts it can't do without, those it can show, and those it shows at first. */
    val always: Set<Part> = emptySet(),
    val offered: Set<Part> = emptySet(),
    val shown: Set<Part> = offered,
) {
    DAY(
        "day",
        DayWidget::class.java,
        356f,
        208f,
        Crop(top = 0.432f, shade = 0.36f, foot = 0.62f),
        offered = setOf(Part.TIMER, Part.LINE, Part.TIMES, Part.DATE, Part.PLACE),
        shown = setOf(Part.TIMER, Part.LINE, Part.TIMES, Part.DATE),
    ),
    SUN("sun", SunPathWidget::class.java, 356f, 184f, Crop(top = 0.372f, shade = 0.34f, foot = 0.66f)),
    STRIP("strip", SixTimesWidget::class.java, 356f, 84f, Crop(top = 0.432f, shade = 0.62f, foot = 0.70f, middle = 0.65f)),
    SLIM(
        "slim",
        SlimWidget::class.java,
        356f,
        76f,
        Crop(top = 0.425f, shade = 0.50f, foot = 0.60f, middle = 0.50f),
        offered = setOf(Part.TIMER, Part.DATE, Part.PLACE),
        shown = setOf(Part.TIMER, Part.DATE),
    ),
    NEXT("next", NextPrayerWidget::class.java, 170f, 170f, offered = setOf(Part.TIMER, Part.TIME)),
    RING(
        "ring",
        RingWidget::class.java,
        170f,
        170f,
        Crop(top = 0.13f, shade = 0.34f, foot = 0.40f),
        offered = setOf(Part.TIMER, Part.TIME),
    ),
    HIJRI_DAY(
        "hijriDay",
        HijriDayWidget::class.java,
        170f,
        170f,
        Crop(top = 0.10f, shade = 0.22f, foot = 0.42f),
        offered = setOf(Part.DATE),
    ),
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
        offered = setOf(Part.TIMER, Part.DATE, Part.PLACE),
    ),
    HIJRI_MONTH(
        "hijriMonth",
        HijriMonthWidget::class.java,
        356f,
        330f,
        Crop(top = 0.06f, shade = 0.26f, foot = 0.46f),
        offered = setOf(Part.TIME),
    ),

    // Glass, with a timer as the largest thing on them (GlassArt.kt).
    GLASS_SMALL(
        "glassSmall",
        GlassSmallWidget::class.java,
        82f,
        82f,
        look = Look.Glass(START_LEVEL),
        always = setOf(Part.TIMER),
    ),
    GLASS_WIDE(
        "glassWide",
        GlassWideWidget::class.java,
        179f,
        82f,
        look = Look.Glass(START_LEVEL),
        always = setOf(Part.TIMER),
    ),
    GLASS(
        "glass",
        GlassWidget::class.java,
        179f,
        179f,
        look = Look.Glass(START_LEVEL),
        always = setOf(Part.TIMER),
        offered = setOf(Part.LINE, Part.TIME, Part.DATE),
        shown = setOf(Part.LINE, Part.TIME),
    ),
    GLASS_DAY(
        "glassDay",
        GlassDayWidget::class.java,
        372f,
        179f,
        Crop(top = 0.432f, shade = 0.36f, foot = 0.62f),
        look = Look.Glass(START_LEVEL),
        always = setOf(Part.TIMER),
        offered = setOf(Part.LINE, Part.TIMES, Part.DATE, Part.PLACE),
        shown = setOf(Part.TIMES, Part.DATE, Part.PLACE),
    ),

    // The same on Samsung's lock screen, which the user adds there.
    LOCK_SMALL(
        "lockSmall",
        LockSmallWidget::class.java,
        61f,
        61f,
        look = Look.Lock,
        keepsItsLook = true,
        always = setOf(Part.TIMER),
    ),
    LOCK_WIDE(
        "lockWide",
        LockWideWidget::class.java,
        137f,
        61f,
        look = Look.Lock,
        keepsItsLook = true,
        always = setOf(Part.TIMER),
    ),

    // The first six, on their own teal card (FirstArt.kt).
    MINI("MiniWidget", MiniWidget::class.java, 170f, 84f, look = Look.Card(TEAL), keepsItsLook = true),
    DATE_LOCATION(
        "DateLocationWidget",
        DateLocationWidget::class.java,
        356f,
        84f,
        look = Look.Card(TEAL),
        keepsItsLook = true,
    ),
    PRAYER_STRIP(
        "PrayerStripWidget",
        PrayerStripWidget::class.java,
        356f,
        84f,
        look = Look.Card(TEAL),
        keepsItsLook = true,
    ),
    FULL_HORIZONTAL(
        "FullHorizontalWidget",
        FullHorizontalWidget::class.java,
        356f,
        184f,
        look = Look.Card(TEAL),
        keepsItsLook = true,
    ),
    DIGITAL_CLOCK(
        "DigitalClockWidget",
        DigitalClockWidget::class.java,
        263f,
        184f,
        look = Look.Card(TEAL),
        keepsItsLook = true,
    ),
    FULL_VERTICAL(
        "FullVerticalWidget",
        FullVerticalWidget::class.java,
        263f,
        270f,
        look = Look.Card(TEAL),
        keepsItsLook = true,
    ),
    ;

    /** One of the first six. */
    val isFirst get() = look == Look.Card(TEAL)

    /** Shows the time now, drawn again each minute. */
    val hasClock get() = this == MINI || this == DIGITAL_CLOCK

    /** Shows how far the day has got, so it must be drawn again between prayers. */
    val moves get() = this == SUN || this == RING

    /** Whether it must be drawn again each minute with these [parts]. */
    fun ticks(parts: Set<Part>) = Part.TIMER in parts || hasClock || this == DATE_LOCATION || this == FULL_HORIZONTAL
}

/**
 * What a screen reader says for [widget]: what its picture shows, in the
 * app's words. [timer] is its timer in words, if it has one.
 */
fun spoken(widget: DrawnWidget, parts: Set<Part>, scene: Scene, timer: String?): String {
    val timed = { cell: Cell -> "${cell.name} ${cell.clock.digits} ${cell.clock.suffix}".trim() }
    val hijri = with(scene.hijri) { "$dayText $month $year" }
    val next = timed(scene.next)
    val six = scene.cells.filterNotNull().map(timed)
    val chosen = listOfNotNull(
        timer ?: next,
        timed(scene.timed).takeIf { timer != null && Part.TIME in parts },
        hijri.takeIf { Part.DATE in parts },
        scene.place.takeIf { Part.PLACE in parts },
    )
    return when (widget) {
        DrawnWidget.RAMADAN -> listOf("${scene.ramadan.title} ${scene.ramadan.detail}")
        DrawnWidget.HIJRI_DAY -> listOfNotNull(hijri, scene.longDate.takeIf { Part.DATE in parts })
        DrawnWidget.HIJRI_MONTH -> listOfNotNull(hijri, next.takeIf { Part.TIME in parts })
        DrawnWidget.STRIP, DrawnWidget.SUN, DrawnWidget.LIST, DrawnWidget.PRAYER_STRIP -> chosen + six
        DrawnWidget.DAY, DrawnWidget.GLASS_DAY -> if (Part.TIMES in parts) chosen + six else chosen
        DrawnWidget.MINI -> listOf(next)
        DrawnWidget.DATE_LOCATION -> listOf(next, scene.date, scene.shortHijri, scene.place)
        DrawnWidget.DIGITAL_CLOCK -> listOf(next, scene.date, scene.shortHijri)
        DrawnWidget.FULL_HORIZONTAL, DrawnWidget.FULL_VERTICAL ->
            listOf(next, scene.date, scene.shortHijri, scene.place) + six
        else -> chosen
    }.joinToString(". ")
}
