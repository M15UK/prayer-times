package com.mesharialsadoun.prayer_times.alerts

import org.json.JSONObject

/** The action the notifications plugin gives the intent when an alert opens the app. */
private const val OPENED_FROM_NOTIFICATION = "SELECT_NOTIFICATION"

/**
 * True when the app was opened by a prayer alert that may show over the lock
 * screen (its payload says so; lib/data/alert_payload.dart). Any other launch
 * needs the phone unlocked as usual.
 */
fun isOverLockScreenAlert(action: String?, payload: String?): Boolean {
    if (action != OPENED_FROM_NOTIFICATION || payload == null) return false
    return runCatching { JSONObject(payload).optBoolean("overLockScreen") }.getOrDefault(false)
}
