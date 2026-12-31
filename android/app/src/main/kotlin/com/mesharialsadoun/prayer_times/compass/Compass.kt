package com.mesharialsadoun.prayer_times.compass

import android.app.Activity
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel

/** How much each new reading of the field counts: about a third of a second to settle. */
private const val FIELD_SHARE = 0.06

/** Android gives the Earth's field in nanotesla, and measures in microtesla. */
private const val NANO_PER_MICRO = 1000.0

/**
 * Tells the Qibla tab which way the phone faces, from true north, whether its
 * compass needs calibrating, and whether metal nearby pulls it off north
 * (lib/data/compass.dart). The sensors run only while the tab listens.
 */
class Compass(private val activity: Activity) : EventChannel.StreamHandler, SensorEventListener {
    private val sensors = activity.getSystemService(SensorManager::class.java)
    private val matrix = FloatArray(9)
    private var events: EventChannel.EventSink? = null

    /** From magnetic to true north, in degrees, at the user's place. */
    private var declination = 0f

    /** The Earth's own magnetic field at the user's place. */
    private var earth = MagneticField(level = 0.0, up = 0.0)

    /** The field as last measured, along the phone's own sides. */
    private var measured: FloatArray? = null

    /** The field around the phone, smoothed. */
    private var nearby: MagneticField? = null
    private var isDisturbed = false

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        val (latitude, longitude) = (arguments as? List<*>)?.filterIsInstance<Double>()?.takeIf { it.size == 2 }
            ?: return sink.error("bad_place", "The place must be a latitude and a longitude", null)
        val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (sensor == null || !sensors.registerListener(this, sensor, SensorManager.SENSOR_DELAY_GAME)) {
            return sink.error("no_compass", "This phone has no compass", null)
        }
        val field = GeomagneticField(
            latitude.toFloat(),
            longitude.toFloat(),
            0f,
            System.currentTimeMillis(),
        )
        declination = field.declination
        // Android's Z points down.
        earth = MagneticField(field.horizontalStrength / NANO_PER_MICRO, -field.z / NANO_PER_MICRO)
        measured = null
        nearby = null
        isDisturbed = false
        // Without it the compass still works; only this check is missing.
        sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)?.let {
            sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME)
        }
        events = sink
    }

    override fun onCancel(arguments: Any?) {
        sensors.unregisterListener(this)
        events = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            measured = event.values.clone()
            return
        }
        SensorManager.getRotationMatrixFromVector(matrix, event.values)
        measured?.let { checkField(fieldOf(matrix, it)) }
        @Suppress("DEPRECATION") // its replacement needs Android 11
        val rotation = activity.windowManager.defaultDisplay.rotation
        val heading = (headingOf(matrix, rotation) + declination + 360) % 360
        val isWeak = event.accuracy <= SensorManager.SENSOR_STATUS_ACCURACY_LOW
        events?.success(listOf(heading, isWeak, isDisturbed))
    }

    private fun checkField(now: MagneticField) {
        val before = nearby ?: now
        val smoothed = MagneticField(
            level = before.level + FIELD_SHARE * (now.level - before.level),
            up = before.up + FIELD_SHARE * (now.up - before.up),
        )
        nearby = smoothed
        isDisturbed = isDisturbed(smoothed, earth, already = isDisturbed)
    }

    // Each reading carries its own accuracy.
    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) = Unit
}
