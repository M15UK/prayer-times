package com.mesharialsadoun.prayer_times.widget

import android.app.Activity
import android.util.SizeF
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

private const val CHANNEL = "com.mesharialsadoun.prayer_times/widgets"

/** Answers the app's pages about its widgets (lib/data/widget_channel.dart). */
class WidgetCalls(private val activity: Activity) : MethodChannel.MethodCallHandler {
    // In the background, one at a time: drawing widgets on the screen's own
    // thread would make the app stutter.
    fun listen(messenger: BinaryMessenger) =
        MethodChannel(messenger, CHANNEL, StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue())
            .setMethodCallHandler(this)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) = when (call.method) {
        "publish" -> publish(call.arguments as? String, result)
        "preview" -> withWidget(call, result) { widget, setup -> previewPng(activity, widget, setup) }
        "add" -> withWidget(call, result, ::add)
        "placed" -> result.success(placed())
        "save" -> save(call.argument<Int>("id"), call.argument<String>("setup"), result)
        else -> result.notImplemented()
    }

    private fun publish(json: String?, result: MethodChannel.Result) {
        if (json == null) return result.error("bad_payload", "The widget times must be text", null)
        storePayload(activity, json)
        refreshWidgets(activity)
        result.success(null)
    }

    private fun withWidget(call: MethodCall, result: MethodChannel.Result, answer: (DrawnWidget, Setup) -> Any?) {
        val name = call.argument<String>("widget")
        val widget = DrawnWidget.entries.firstOrNull { it.key == name }
            ?: return result.error("bad_widget", "There is no widget called $name", null)
        result.success(answer(widget, setupOf(call.argument<String>("setup"), widget)))
    }

    private fun add(widget: DrawnWidget, setup: Setup): Boolean {
        val moment = artMoment(activity, savedPayload(activity), System.currentTimeMillis())
        val preview = artViews(activity, widget, setup, moment, listOf(SizeF(widget.width, widget.height)))
        return askToAdd(activity, widget.provider, preview)
    }

    /** Every copy on the home or lock screen, each with its own choices. */
    private fun placed(): List<Map<String, Any>> = placedWidgets(activity, savedPayload(activity))
        .map { mapOf("id" to it.id, "widget" to it.widget.key, "setup" to it.setup) }

    private fun save(id: Int?, setup: String?, result: MethodChannel.Result) {
        if (id == null || setup == null || widgetOf(activity, id) == null) {
            return result.error("bad_widget", "There is no widget $id to change", null)
        }
        saveSetup(activity, id, setup)
        refreshWidgets(activity)
        result.success(null)
    }
}
