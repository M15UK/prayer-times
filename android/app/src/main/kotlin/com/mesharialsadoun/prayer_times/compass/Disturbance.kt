package com.mesharialsadoun.prayer_times.compass

import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sqrt

/**
 * A magnetic field, in microtesla: its level part, which is what turns a
 * compass, and its part pointing up (below zero where it points down).
 */
internal data class MagneticField(val level: Double, val up: Double)

/**
 * How much of the Earth's level field something nearby must add before the
 * compass is called disturbed (it can then be some 25 degrees out), and how
 * little before it is no longer.
 */
private const val DISTURBED_FROM = 0.4
private const val DISTURBED_UNTIL = 0.3

/**
 * What the phone [measured] along its right, top and screen, turned the way
 * the world is: [matrix] is Android's 3 by 3 rotation matrix, with a row for
 * east, north and up.
 */
internal fun fieldOf(matrix: FloatArray, measured: FloatArray): MagneticField {
    val up = (0..2).sumOf { matrix[6 + it].toDouble() * measured[it] }
    val square = (0..2).sumOf { measured[it].toDouble() * measured[it] }
    return MagneticField(level = sqrt(max(0.0, square - up * up)), up = up)
}

/**
 * Whether metal or a magnet near the phone pulls its compass off north: the
 * field [measured] is too far from the [earth]'s own at this place. The phone
 * itself still calls such a compass accurate. [already] is whether it was
 * disturbed a moment ago.
 */
// shortcut: cannot see a field that is only swung sideways, at its own
// strength; that needs a direction from something other than the compass.
internal fun isDisturbed(measured: MagneticField, earth: MagneticField, already: Boolean): Boolean {
    val added = hypot(measured.level - earth.level, measured.up - earth.up)
    return added > earth.level * (if (already) DISTURBED_UNTIL else DISTURBED_FROM)
}
