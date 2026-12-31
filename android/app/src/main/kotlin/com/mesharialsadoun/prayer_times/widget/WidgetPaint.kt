package com.mesharialsadoun.prayer_times.widget

import android.content.res.ColorStateList
import android.os.Build
import android.widget.RemoteViews

/**
 * The colours to paint the widgets, or null for the layouts' own teal: on
 * Android 7–11 (which can't recolour a widget's shapes), or when the app
 * sends none.
 */
fun widgetPalette(payload: Payload): WidgetColours? =
    payload.colours.takeIf { Build.VERSION.SDK_INT >= Build.VERSION_CODES.S }

/**
 * Tints [viewId]'s background shape with [colour], keeping its rounded
 * corners and see-through edge; null clears an earlier tint (an update is
 * applied on top of the old widget). Android 12+ only; does nothing before.
 */
fun RemoteViews.tintBackground(viewId: Int, colour: Int?) {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
    setColorStateList(viewId, "setBackgroundTintList", colour?.let(ColorStateList::valueOf))
}
