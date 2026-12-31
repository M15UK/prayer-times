package com.mesharialsadoun.prayer_times.alerts

import org.json.JSONObject

/**
 * The entrance only the app's own alerts use to open it (the activity-alias in
 * AndroidManifest.xml). It isn't exported, so another app can't come in here;
 * MainActivity's own entrance is open to every app.
 */
const val OPEN_ALERT = "com.mesharialsadoun.prayer_times.OpenAlert"

/**
 * True when the app was opened by a prayer alert that may show over the lock
 * screen (its payload says so; lib/data/alert_payload.dart). [entrance] is the
 * class name the intent came in by. Any other launch needs the phone unlocked
 * as usual, whatever its payload claims.
 */
fun isOverLockScreenAlert(entrance: String?, payload: String?): Boolean {
    if (entrance != OPEN_ALERT || payload == null) return false
    return runCatching { JSONObject(payload).optBoolean("overLockScreen") }.getOrDefault(false)
}
