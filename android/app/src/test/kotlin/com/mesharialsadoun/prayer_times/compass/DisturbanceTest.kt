package com.mesharialsadoun.prayer_times.compass

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DisturbanceTest {
    /** London's own field, in microtesla. */
    private val london = MagneticField(level = 19.6, up = -45.4)

    @Test
    fun `splits what the phone measures into its level part and its part pointing up`() {
        // Lying flat: the phone's top points north, its screen up.
        val flat = floatArrayOf(1f, 0f, 0f, 0f, 1f, 0f, 0f, 0f, 1f)
        val lying = fieldOf(flat, floatArrayOf(0f, 19.6f, -45.4f))
        assertEquals(19.6, lying.level, 0.01)
        assertEquals(-45.4, lying.up, 0.01)

        // The same field held upright: the phone's top points up.
        val upright = floatArrayOf(1f, 0f, 0f, 0f, 0f, -1f, 0f, 1f, 0f)
        val held = fieldOf(upright, floatArrayOf(0f, -45.4f, -19.6f))
        assertEquals(19.6, held.level, 0.01)
        assertEquals(-45.4, held.up, 0.01)
    }

    @Test
    fun `London's own field, read a little wrong, is not disturbed`() {
        assertFalse(isDisturbed(london, london, already = false))
        assertFalse(isDisturbed(MagneticField(level = 23.0, up = -43.0), london, already = false))
    }

    @Test
    fun `a flat in London whose metal pulls the compass is disturbed`() {
        // Measured on a Galaxy Fold, which called its accuracy high.
        for (measured in listOf(MagneticField(34.9, -69.3), MagneticField(26.5, -74.1))) {
            assertTrue(isDisturbed(measured, london, already = false))
        }
    }

    @Test
    fun `a field weakened by metal is disturbed too`() {
        assertTrue(isDisturbed(MagneticField(level = 10.0, up = -30.0), london, already = false))
    }

    @Test
    fun `on the edge it stays as it was, so the words do not flicker`() {
        val edge = MagneticField(level = london.level + 0.35 * london.level, up = london.up)

        assertFalse(isDisturbed(edge, london, already = false))
        assertTrue(isDisturbed(edge, london, already = true))
    }
}
