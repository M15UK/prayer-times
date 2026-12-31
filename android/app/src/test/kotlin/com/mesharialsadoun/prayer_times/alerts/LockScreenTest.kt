package com.mesharialsadoun.prayer_times.alerts

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element

class LockScreenTest {
    private val mainActivity = "com.mesharialsadoun.prayer_times.MainActivity"

    @Test
    fun showsOverTheLockScreenOnlyForAnAlertThatMay() {
        assertTrue(isOverLockScreenAlert(OPEN_ALERT, """{"title":"Asr","overLockScreen":true}"""))
        assertFalse(isOverLockScreenAlert(OPEN_ALERT, """{"title":"Asr","overLockScreen":false}"""))
    }

    @Test
    fun neverForAPayloadThatIsNotOurs() {
        assertFalse(isOverLockScreenAlert(OPEN_ALERT, null))
        assertFalse(isOverLockScreenAlert(OPEN_ALERT, "not json"))
    }

    @Test
    fun neverThroughTheDoorOtherAppsCanOpenWhateverTheyClaim() {
        assertFalse(isOverLockScreenAlert(mainActivity, """{"title":"Asr","overLockScreen":true}"""))
        assertFalse(isOverLockScreenAlert(null, """{"title":"Asr","overLockScreen":true}"""))
    }

    @Test
    fun otherAppsCannotOpenTheAlertsOwnDoor() {
        val manifest = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/AndroidManifest.xml"))
        val aliases = manifest.getElementsByTagName("activity-alias")
        val door = (0 until aliases.length).map { aliases.item(it) as Element }
            .single { "com.mesharialsadoun.prayer_times" + it.getAttribute("android:name") == OPEN_ALERT }

        assertEquals("false", door.getAttribute("android:exported"))
        assertEquals(".MainActivity", door.getAttribute("android:targetActivity"))
    }
}
