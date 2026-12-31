package com.mesharialsadoun.prayer_times.compass

import android.view.Surface
import org.junit.Assert.assertEquals
import org.junit.Test

// Each matrix has a row for east, north and up: how much of the phone's own
// right, top and screen side points that way.
class HeadingTest {
    private val flatFacingNorth = floatArrayOf(1f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 1f)
    private val flatFacingEast = floatArrayOf(0f, 1f, 0f, -1f, 0f, 0f, 0f, 0f, 1f)
    private val uprightFacingNorth = floatArrayOf(1f, 0f, 0f, 0f, 0f, -1f, 0f, 1f, 0f)
    private val uprightFacingEast = floatArrayOf(0f, 0f, -1f, -1f, 0f, 0f, 0f, 1f, 0f)

    @Test
    fun `lying flat, it faces where the top of the phone points`() {
        assertEquals(0.0, headingOf(flatFacingNorth, Surface.ROTATION_0), 0.01)
        assertEquals(90.0, headingOf(flatFacingEast, Surface.ROTATION_0), 0.01)
    }

    @Test
    fun `held upright, it faces where the back of the phone points`() {
        assertEquals(0.0, headingOf(uprightFacingNorth, Surface.ROTATION_0), 0.01)
        assertEquals(90.0, headingOf(uprightFacingEast, Surface.ROTATION_0), 0.01)
    }

    @Test
    fun `with the screen turned, it faces where the top of the picture points`() {
        // The phone's top is north: its right side is east, its left is west.
        assertEquals(90.0, headingOf(flatFacingNorth, Surface.ROTATION_90), 0.01)
        assertEquals(180.0, headingOf(flatFacingNorth, Surface.ROTATION_180), 0.01)
        assertEquals(270.0, headingOf(flatFacingNorth, Surface.ROTATION_270), 0.01)
    }

    @Test
    fun `is always from 0 up to 360`() {
        // Just west of north.
        val a = Math.toRadians(-10.0)
        val (s, c) = Math.sin(a).toFloat() to Math.cos(a).toFloat()
        val flatFacing350 = floatArrayOf(c, s, 0f, -s, c, 0f, 0f, 0f, 1f)

        assertEquals(350.0, headingOf(flatFacing350, Surface.ROTATION_0), 0.01)
    }
}
