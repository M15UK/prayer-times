package com.mesharialsadoun.prayer_times.alerts

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LockScreenTest {
    private val opened = "SELECT_NOTIFICATION"

    @Test
    fun showsOverTheLockScreenOnlyForAnAlertThatMay() {
        assertTrue(isOverLockScreenAlert(opened, """{"title":"Asr","overLockScreen":true}"""))
        assertFalse(isOverLockScreenAlert(opened, """{"title":"Asr","overLockScreen":false}"""))
    }

    @Test
    fun neverForAnOrdinaryLaunchOrAPayloadThatIsNotOurs() {
        assertFalse(isOverLockScreenAlert("android.intent.action.MAIN", """{"overLockScreen":true}"""))
        assertFalse(isOverLockScreenAlert(opened, null))
        assertFalse(isOverLockScreenAlert(opened, "not json"))
    }
}
