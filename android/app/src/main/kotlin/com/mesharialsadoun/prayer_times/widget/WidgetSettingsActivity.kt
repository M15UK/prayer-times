package com.mesharialsadoun.prayer_times.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * The settings of one widget on the home screen, opened from the home screen
 * itself (touch and hold the widget). Only that page of the app:
 * `widgetSettings` in lib/main.dart.
 */
class WidgetSettingsActivity : FlutterActivity() {
    private val id by lazy {
        intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
    }

    /** Null when another app asks with an id that isn't one of ours. */
    private val widget by lazy { widgetOf(this, id) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Leaving the page keeps the widget: every choice is already saved.
        setResult(Activity.RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id))
        // Before Android 12 it also opens when a widget is first added, which
        // should just be added.
        val adding = Build.VERSION.SDK_INT < Build.VERSION_CODES.S && savedSetup(this, id) == null
        if (adding) refreshWidgets(this)
        if (widget == null || adding) finish()
    }

    override fun getDartEntrypointFunctionName() = "widgetSettings"

    override fun getDartEntrypointArgs() = widget?.let { listOf("$id", it.key, savedSetup(this, id).orEmpty()) }.orEmpty()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        WidgetCalls(this).listen(flutterEngine.dartExecutor.binaryMessenger)
    }
}

/** Which of our widgets has the [id], or null if none does. */
fun widgetOf(context: Context, id: Int): DrawnWidget? {
    val provider = AppWidgetManager.getInstance(context).getAppWidgetInfo(id)?.provider ?: return null
    if (provider.packageName != context.packageName) return null
    return DrawnWidget.entries.firstOrNull { it.provider.name == provider.className }
}
