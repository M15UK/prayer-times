package com.mesharialsadoun.prayer_times.widget

import org.json.JSONException
import org.json.JSONObject

// What each copy of a widget stands on and shows. Pure Kotlin with no
// Android parts, so it is tested on the computer.

/** Something a widget shows that can be switched off. [key] is its name in lib/data/widget_looks.dart. */
enum class Part(val key: String) {
    TIMER("timer"),
    LINE("line"),
    TIME("time"),
    TIMES("times"),
    DATE("date"),
    PLACE("place"),
}

/** What one widget stands on, the parts it shows, and how large its words are, in hundredths of the design's own. */
data class Setup(val look: Look, val parts: Set<Part>, val size: Int = OWN_SIZE)

const val OWN_SIZE = 100

/** From the smallest words that can still be read to the design's own, which fill its card. */
val SIZES = 70..100

/** Clear enough to see the wallpaper, and still a card. */
const val START_LEVEL = 15

/**
 * The choices the app saved for a [widget] as JSON:
 * `{"look": "liquid15", "parts": ["line", "date"], "size": 85}`. Anything
 * missing, broken or unknown is as the widget was designed.
 */
fun setupOf(saved: String?, widget: DrawnWidget): Setup {
    val choices = try {
        JSONObject(saved.orEmpty())
    } catch (_: JSONException) {
        JSONObject() // nothing saved yet, or another version's
    }
    val names = choices.optJSONArray("parts")?.let { parts -> List(parts.length()) { parts.optString(it) } }
    val look = choices.optString("look")
    return Setup(
        look = if (widget.keepsItsLook || look.isEmpty()) widget.look else lookOf(look),
        parts = widget.always + (names?.let { widget.offered.filter { part -> part.key in it } } ?: widget.shown),
        size = choices.optInt("size", OWN_SIZE).coerceIn(SIZES),
    )
}
