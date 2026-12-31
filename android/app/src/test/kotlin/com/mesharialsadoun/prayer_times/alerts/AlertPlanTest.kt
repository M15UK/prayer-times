package com.mesharialsadoun.prayer_times.alerts

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AlertPlanTest {
    // Ids as the app makes them (lib/data/prayer_alerts.dart): Asr (slot 3)
    // on 25 October 2026, its snoozed copy, and its reminder.
    private val asr = StoredAlert(2026102503, at = 100_000, payload = "{}")
    private val snoozedAsr = StoredAlert(2026102528, at = 50_000, payload = "{}")
    private val asrReminder = StoredAlert(2026102553, at = 90_000, payload = "{}")
    private val maghrib = StoredAlert(2026102504, at = 300_000, payload = "{}")

    @Test
    fun keepsASnoozedAlertWhoseTimeStillAlertsWhenThePlanChanges() {
        val nextAsr = StoredAlert(2026102603, at = 900_000, payload = "{}")

        assertEquals(
            listOf(snoozedAsr, nextAsr),
            mergePlan(now = 0, waiting = listOf(snoozedAsr, asr), planned = listOf(nextAsr)),
        )
    }

    @Test
    fun dropsASnoozedAlertOnceItsTimeNoLongerAlertsEvenIfItsReminderDoes() {
        assertEquals(
            listOf(asrReminder, maghrib),
            mergePlan(now = 0, waiting = listOf(snoozedAsr), planned = listOf(asrReminder, maghrib)),
        )
    }

    @Test
    fun keepsADueAlertNotYetShownWhenThePlanChangesInTheSecondsBeforeItsAlarm() {
        // The app plans only what is still to come, so Asr would be lost.
        val nextAsr = StoredAlert(2026102603, at = 900_000, payload = "{}")

        assertEquals(
            listOf(asr, nextAsr),
            mergePlan(now = 100_002, waiting = listOf(asr, maghrib), planned = listOf(nextAsr)),
        )
    }

    @Test
    fun showsADueAlertLoudAndKeepsItShowingForAMinute() {
        val step = alertStep(now = 100_500, waiting = listOf(asr, maghrib), showing = emptyList())

        assertEquals(listOf(asr), step.loud)
        assertEquals(listOf(maghrib), step.waiting)
        assertEquals(listOf(ShowingAlert(asr, since = 100_500)), step.showing)
    }

    @Test
    fun stillSoundsAnAlertAFewMinutesLateAsInexactAlarmsCanBe() {
        val now = asr.at + 5 * 60_000
        val step = alertStep(now, waiting = listOf(asr), showing = emptyList())

        assertEquals(listOf(asr), step.loud)
        assertEquals(listOf(ShowingAlert(asr, since = now)), step.showing)
    }

    @Test
    fun dropsAnAlertTooLateToShow() {
        val step = alertStep(now = asr.at + LATE_MS, waiting = listOf(asr), showing = emptyList())

        assertEquals(emptyList<StoredAlert>(), step.loud)
        assertEquals(emptyList<StoredAlert>(), step.waiting)
    }

    @Test
    fun quietensALoudAlertAfterItsMinute() {
        val showing = listOf(ShowingAlert(asr, since = 100_000))

        assertEquals(
            emptyList<StoredAlert>(),
            alertStep(now = 159_999, waiting = emptyList(), showing = showing).quieten,
        )
        val step = alertStep(now = 160_000, waiting = emptyList(), showing = showing)
        assertEquals(listOf(asr), step.quieten)
        assertEquals(emptyList<ShowingAlert>(), step.showing)
    }

    @Test
    fun wakesAtTheNextAlertOrTheEndOfALoudMinuteWhicheverComesFirst() {
        val step = alertStep(now = 100_000, waiting = listOf(asr, maghrib), showing = emptyList())
        assertEquals(160_000L, step.wakeAt) // Asr goes quiet before Maghrib

        val later = alertStep(now = 100_000, waiting = listOf(maghrib), showing = emptyList())
        assertEquals(300_000L, later.wakeAt)
    }

    @Test
    fun doesNotWakeWhenNothingIsLeft() {
        assertNull(alertStep(now = 0, waiting = emptyList(), showing = emptyList()).wakeAt)
    }

    @Test
    fun readsSnoozesRemindersAndTheirTimeFromTheIdAsTheAppDoes() {
        assertEquals(2026102528, snoozeIdFor(2026102503))
        assertEquals(2026102528, snoozeIdFor(2026102528)) // snoozed again
        assertTrue(isSnoozeId(2026102528))
        assertFalse(isSnoozeId(2026102503))
        assertFalse(isSnoozeId(2026102553))
        assertTrue(isReminderId(2026102553))
        assertFalse(isReminderId(2026102528))
        assertEquals(3, slotOf(2026102503))
        assertEquals(3, slotOf(2026102528))
        assertEquals(3, slotOf(2026102553))
    }

    @Test
    fun readsTheAlertsBackAsTheyWereSaved() {
        val alerts = listOf(asr.copy(payload = """{"title":"Asr"}"""), maghrib)
        val showing = listOf(ShowingAlert(asr, since = 7))

        assertEquals(alerts, parseAlerts(alertsJson(alerts)))
        assertEquals(showing, parseShowing(showingJson(showing)))
        assertEquals(emptyList<StoredAlert>(), parseAlerts("not json"))
    }

    @Test
    fun readsWhatAnAlertShowsAndIgnoresOneThatIsNotOurs() {
        val payload = JSONObject()
            .put("kind", "sound")
            .put("title", "Asr")
            .put("body", "14:17 · London")
            .put("time", "14:17")
            .put("detail", "London")
            .put("snoozeMinutes", 10)
            .put("overLockScreen", true)
            .put(
                "labels",
                JSONObject()
                    .put("stop", "Stop")
                    .put("snooze", "Snooze")
                    .put("soundChannel", "Prayer alerts")
                    .put("silentChannel", "Silent prayer alerts")
                    .put("reminderChannel", "Prayer reminders"),
            )
            .toString()

        val content = alertContent(payload)

        assertEquals("Asr", content?.title)
        assertEquals("14:17", content?.time)
        assertEquals("London", content?.detail)
        assertEquals(10, content?.snoozeMinutes)
        assertEquals(true, content?.overLockScreen)
        assertEquals(false, content?.silent)
        assertEquals("Snooze", content?.snooze)
        assertNull(alertContent("{}"))
        assertNull(alertContent("not json"))
    }

    @Test
    fun givesEachKindItsOwnChannelAsBefore() {
        assertEquals(PRAYER_CHANNEL, channelOf(silent = false, reminder = false))
        assertEquals(SILENT_CHANNEL, channelOf(silent = true, reminder = false))
        assertEquals(SILENT_CHANNEL, channelOf(silent = true, reminder = true))
        assertEquals(REMINDER_CHANNEL, channelOf(silent = false, reminder = true))
        assertEquals("prayer_alerts", PRAYER_CHANNEL) // the plugin's ids, so settings carry over
    }

    @Test
    fun writesEachTimesNameInCalligraphy() {
        assertEquals("العصر", artFor(2026102503))
        assertEquals("الفجر", artFor(2026102525)) // Fajr's snoozed copy
        assertEquals("العشاء", artFor(2026102555))
        assertEquals("الشروق", artFor(2026102501))
        // Another app can open the app with an alert of its own making.
        assertEquals("الفجر", artFor(-1))
    }

    @Test
    fun drawsAWordFinalQafWholeWithItsDots() {
        // The font's usual end-of-word ق has no dots; its alternate has both.
        assertEquals("'jalt' 1", artFeatures("الشروق"))
        assertEquals(null, artFeatures("العصر"))
    }

    @Test
    fun findsTheAmOrPmToShowSmallAsTheAppDoes() {
        assertEquals(5, clockMarkerStart("11:57 AM"))
        assertEquals(4, clockMarkerStart("6:05 PM"))
        assertEquals(5, clockMarkerStart("11:57 ص")) // Arabic
        assertNull(clockMarkerStart("05:04")) // 24-hour: nothing to shrink
    }

    @Test
    fun knowsArabicRunsRightToLeft() {
        assertTrue(isRtl("العصر بعد 15 د"))
        assertFalse(isRtl("Asr in 15 min"))
        assertFalse(isRtl("14:17"))
    }
}
