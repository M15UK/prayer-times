package com.mesharialsadoun.prayer_times

import android.app.KeyguardManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.SizeF
import android.view.WindowManager
import com.mesharialsadoun.prayer_times.alerts.AlertScheduler
import com.mesharialsadoun.prayer_times.alerts.isOverLockScreenAlert
import com.mesharialsadoun.prayer_times.compass.Compass
import com.mesharialsadoun.prayer_times.dnd.DndScheduler
import com.mesharialsadoun.prayer_times.widget.DrawnWidget
import com.mesharialsadoun.prayer_times.widget.WIDGET_STYLES
import com.mesharialsadoun.prayer_times.widget.artMoment
import com.mesharialsadoun.prayer_times.widget.artViews
import com.mesharialsadoun.prayer_times.widget.askToAdd
import com.mesharialsadoun.prayer_times.widget.lookOf
import com.mesharialsadoun.prayer_times.widget.previewPng
import com.mesharialsadoun.prayer_times.widget.refreshWidgets
import com.mesharialsadoun.prayer_times.widget.savedPayload
import com.mesharialsadoun.prayer_times.widget.storePayload
import com.mesharialsadoun.prayer_times.widget.stylePng
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showOverLockScreenFor(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        showOverLockScreenFor(intent)
    }

    // Once the alert's page is gone (closed, or the screen turned off), the
    // app needs the phone unlocked again.
    override fun onStop() {
        super.onStop()
        showOverLockScreen(false)
    }

    // Off as well as on: another app's intent, sent while an alert's page is
    // over the lock screen, must not show there in its place.
    private fun showOverLockScreenFor(intent: Intent?) =
        showOverLockScreen(isOverLockScreenAlert(intent?.component?.className, intent?.getStringExtra("payload")))

    private fun showOverLockScreen(on: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(on)
            setTurnScreenOn(on)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (on) window.addFlags(flags) else window.clearFlags(flags)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        // The home-screen widgets' times, previews and adding
        // (lib/data/widget_channel.dart). In the background, one at a time:
        // drawing them on the screen's own thread would make the app stutter.
        MethodChannel(messenger, WIDGET_CHANNEL, StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue())
            .setMethodCallHandler(::onWidgetCall)
        // The prayer alerts, Do Not Disturb times, and whether the phone is
        // locked (lib/data/alert_channel.dart).
        MethodChannel(messenger, ALERTS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "replaceAlerts", "scheduleAlert" -> when (val json = call.arguments as? String) {
                    null -> result.error("bad_alerts", "The alerts must be text", null)
                    else -> {
                        if (call.method == "replaceAlerts") {
                            AlertScheduler.replace(this, json)
                        } else {
                            AlertScheduler.add(this, json)
                        }
                        result.success(null)
                    }
                }
                "cancelAlert" -> when (val id = call.arguments as? Int) {
                    null -> result.error("bad_id", "The alert's id must be a number", null)
                    else -> {
                        AlertScheduler.cancel(this, id)
                        result.success(null)
                    }
                }
                "scheduleDnd" -> when (val json = call.arguments as? String) {
                    null -> result.error("bad_windows", "The Do Not Disturb times must be text", null)
                    else -> {
                        DndScheduler.store(this, json)
                        result.success(null)
                    }
                }
                "isLocked" -> result.success(getSystemService(KeyguardManager::class.java).isKeyguardLocked)
                else -> result.notImplemented()
            }
        }
        // Which way the phone faces, for the Qibla tab (lib/data/compass.dart).
        EventChannel(messenger, COMPASS_CHANNEL).setStreamHandler(Compass(this))
        // Sharing the app (lib/data/share_channel.dart), the buzz on facing
        // the Qibla (lib/data/compass.dart), and the app's own version and
        // its newer one's download (lib/data/app_update.dart).
        MethodChannel(messenger, APP_CHANNEL).setMethodCallHandler { call, result ->
            val text = call.arguments as? String
            when {
                call.method == "buzz" -> {
                    buzz()
                    result.success(null)
                }
                call.method == "version" ->
                    result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                call.method == "open" -> open(text, result)
                call.method != "share" -> result.notImplemented()
                text == null -> result.error("bad_text", "The text to share must be text", null)
                else -> {
                    val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
                    startActivity(Intent.createChooser(send, null))
                    result.success(null)
                }
            }
        }
    }

    private fun onWidgetCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "publish") {
            val json = call.arguments as? String
                ?: return result.error("bad_payload", "The widget times must be text", null)
            storePayload(this, json)
            refreshWidgets(this)
            return result.success(null)
        }
        if (call.method != "preview" && call.method != "add") return result.notImplemented()
        val adding = call.method == "add"
        val name = call.argument<String>("widget")
        val look = lookOf(call.argument<String>("look"))
        val drawn = DrawnWidget.entries.firstOrNull { it.key == name }
        val style = WIDGET_STYLES.firstOrNull { it.provider.simpleName == name }
        when {
            drawn != null && adding -> {
                val moment = artMoment(this, savedPayload(this), System.currentTimeMillis())
                val preview = artViews(this, drawn, look, moment, listOf(SizeF(drawn.width, drawn.height)))
                result.success(askToAdd(this, drawn.provider, preview))
            }
            drawn != null -> result.success(previewPng(this, drawn, look))
            style != null && adding -> result.success(askToAdd(this, style.provider))
            style != null -> {
                val (width, height) = listOf("width", "height").map { (call.argument<Double>(it) ?: 0.0).toFloat() }
                if (width < 1 || height < 1) return result.error("bad_size", "A widget needs a size", null)
                runOnUiThread { result.success(stylePng(this, style, width, height)) }
            }
            else -> result.error("bad_widget", "There is no widget called $name", null)
        }
    }

    private fun open(url: String?, result: MethodChannel.Result) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
            result.success(null)
        } catch (error: ActivityNotFoundException) {
            result.error("no_browser", "Nothing on this phone can open $url", null)
        }
    }

    private fun buzz() {
        val vibrator = getSystemService(Vibrator::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createOneShot(BUZZ_MS, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(BUZZ_MS)
        }
    }

    private companion object {
        const val BUZZ_MS = 90L
        const val COMPASS_CHANNEL = "com.mesharialsadoun.prayer_times/compass"
        const val WIDGET_CHANNEL = "com.mesharialsadoun.prayer_times/widgets"
        const val ALERTS_CHANNEL = "com.mesharialsadoun.prayer_times/alerts"
        const val APP_CHANNEL = "com.mesharialsadoun.prayer_times/app"
    }
}
