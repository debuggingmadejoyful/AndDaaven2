package tech.debuggingmadejoyful.nertefilla

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.SystemClock
import android.view.WindowInsets
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "davening/insets").setMethodCallHandler { call, result ->
            when (call.method) {
                "statusBarTop" -> result.success(statusBarTop())
                else -> result.notImplemented()
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "davening/compass")
            .setStreamHandler(CompassStreamHandler(applicationContext))
    }

    private fun statusBarTop(): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return window.decorView.rootWindowInsets?.getInsets(WindowInsets.Type.statusBars())?.top
    }
}

private class CompassStreamHandler(
    private val context: Context,
) : EventChannel.StreamHandler, SensorEventListener {
    private var sensorManager: SensorManager? = null
    private var eventSink: EventChannel.EventSink? = null
    private var usingRotationVector = false
    private var isTrueNorth = false
    private var declinationDeg = 0f

    private val rotationMatrix = FloatArray(9)
    private val gravity = FloatArray(3)
    private val geomagnetic = FloatArray(3)
    private var hasGravity = false
    private var hasGeomagnetic = false

    private var smoothedSin = 0.0
    private var smoothedCos = 0.0
    private var hasSmoothed = false
    private var lastEmitMs = 0L

    private var lastAccuracyStatus: Int? = null
    private var needsCalibration = false

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        if (events == null) return
        reset()

        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Number)?.toDouble()
        val lon = (args?.get("lon") as? Number)?.toDouble()
        if (lat != null && lon != null) {
            isTrueNorth = true
            declinationDeg = GeomagneticField(
                lat.toFloat(),
                lon.toFloat(),
                0f,
                System.currentTimeMillis(),
            ).declination
        } else {
            isTrueNorth = false
            declinationDeg = 0f
        }

        val manager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        if (manager == null) {
            events.success(mapOf("available" to false))
            return
        }

        val rotationSensor = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (rotationSensor != null) {
            usingRotationVector = true
            sensorManager = manager
            eventSink = events
            manager.registerListener(this, rotationSensor, SensorManager.SENSOR_DELAY_UI)
            return
        }

        val accelSensor = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val magSensor = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (accelSensor != null && magSensor != null) {
            usingRotationVector = false
            sensorManager = manager
            eventSink = events
            manager.registerListener(this, accelSensor, SensorManager.SENSOR_DELAY_UI)
            manager.registerListener(this, magSensor, SensorManager.SENSOR_DELAY_UI)
            return
        }

        events.success(mapOf("available" to false))
    }

    override fun onCancel(arguments: Any?) {
        reset()
    }

    override fun onSensorChanged(event: SensorEvent) {
        val sink = eventSink ?: return

        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR -> {
                SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                updateAccuracyIfUnset(event.accuracy)
            }
            Sensor.TYPE_ACCELEROMETER -> {
                System.arraycopy(event.values, 0, gravity, 0, 3)
                hasGravity = true
                if (!hasGeomagnetic) return
                if (!SensorManager.getRotationMatrix(rotationMatrix, null, gravity, geomagnetic)) return
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                System.arraycopy(event.values, 0, geomagnetic, 0, 3)
                hasGeomagnetic = true
                updateAccuracyIfUnset(event.accuracy)
                if (!hasGravity) return
                if (!SensorManager.getRotationMatrix(rotationMatrix, null, gravity, geomagnetic)) return
            }
            else -> return
        }

        val east = rotationMatrix[1] - rotationMatrix[2]
        val north = rotationMatrix[4] - rotationMatrix[5]
        if (east * east + north * north <= 1e-6f) return

        var azimuthDeg = Math.toDegrees(atan2(east.toDouble(), north.toDouble())) + declinationDeg
        azimuthDeg = ((azimuthDeg % 360.0) + 360.0) % 360.0

        val rad = Math.toRadians(azimuthDeg)
        val sinVal = sin(rad)
        val cosVal = cos(rad)
        if (!hasSmoothed) {
            smoothedSin = sinVal
            smoothedCos = cosVal
            hasSmoothed = true
        } else {
            val alpha = 0.25
            smoothedSin += alpha * (sinVal - smoothedSin)
            smoothedCos += alpha * (cosVal - smoothedCos)
        }

        val nowMs = SystemClock.elapsedRealtime()
        if (nowMs - lastEmitMs < 50L) return
        lastEmitMs = nowMs

        var smoothedDeg = Math.toDegrees(atan2(smoothedSin, smoothedCos))
        smoothedDeg = ((smoothedDeg % 360.0) + 360.0) % 360.0

        sink.success(
            mapOf(
                "available" to true,
                "heading" to smoothedDeg,
                "isTrueNorth" to isTrueNorth,
                "accuracy" to accuracyDegEstimate(),
                "needsCalibration" to needsCalibration,
            ),
        )
    }

    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {
        if (usingRotationVector && sensor.type != Sensor.TYPE_ROTATION_VECTOR) return
        if (!usingRotationVector && sensor.type != Sensor.TYPE_MAGNETIC_FIELD) return
        applyAccuracy(accuracy)
    }

    private fun updateAccuracyIfUnset(accuracy: Int) {
        if (lastAccuracyStatus == null) {
            applyAccuracy(accuracy)
        }
    }

    private fun applyAccuracy(accuracy: Int) {
        lastAccuracyStatus = accuracy
        needsCalibration = accuracy == SensorManager.SENSOR_STATUS_UNRELIABLE ||
            accuracy == SensorManager.SENSOR_STATUS_ACCURACY_LOW
    }

    private fun accuracyDegEstimate(): Double? = when (lastAccuracyStatus) {
        SensorManager.SENSOR_STATUS_ACCURACY_HIGH -> 5.0
        SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM -> 15.0
        SensorManager.SENSOR_STATUS_ACCURACY_LOW -> 30.0
        SensorManager.SENSOR_STATUS_UNRELIABLE -> 45.0
        else -> null
    }

    private fun reset() {
        sensorManager?.unregisterListener(this)
        sensorManager = null
        eventSink = null
        usingRotationVector = false
        isTrueNorth = false
        declinationDeg = 0f
        hasGravity = false
        hasGeomagnetic = false
        smoothedSin = 0.0
        smoothedCos = 0.0
        hasSmoothed = false
        lastEmitMs = 0L
        lastAccuracyStatus = null
        needsCalibration = false
    }
}
