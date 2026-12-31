package com.mesharialsadoun.prayer_times.compass

import android.view.Surface
import kotlin.math.atan2

/**
 * Which way someone holding the phone faces, in degrees clockwise from
 * magnetic north: where the top of the screen points when it lies flat, and
 * where its back points when it is held up. Adding the two gives a steady
 * answer at every tilt in between.
 *
 * [matrix] is Android's 3 by 3 rotation matrix, with a row for east, north
 * and up; [rotation] is how far the screen's picture is turned
 * (Surface.ROTATION_0 and so on).
 */
internal fun headingOf(matrix: FloatArray, rotation: Int): Double {
    // Where the top of the picture is, along the phone's right (0) or top (1).
    val (axis, sign) = when (rotation) {
        Surface.ROTATION_90 -> 0 to 1
        Surface.ROTATION_180 -> 1 to -1
        Surface.ROTATION_270 -> 0 to -1
        else -> 1 to 1
    }
    val east = sign * matrix[axis] - matrix[2]
    val north = sign * matrix[3 + axis] - matrix[5]
    return (Math.toDegrees(atan2(east, north).toDouble()) + 360) % 360
}
