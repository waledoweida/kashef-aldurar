package com.kashefaldurar.kashef_aldurar

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

/**
 * بوصلة القبلة (lib/qibla/qibla.dart). بتبعت اتجاه الموبايل من الشمال الحقيقي حوالي 25 مرة في الثانية
 * وشاشة القبلة مفتوحة بس؛ الشاشة بتلغي الاشتراك لما التطبيق يروح في الخلفية فالحساسات بتقف عشان البطارية.
 * الأفضل حساس الدوران (Rotation Vector) لأنه بيجمع الجيروسكوب والمغناطيس فبيبقى ثابت؛
 * لو مش موجود بنحسب من حساس الجاذبية والمغناطيس.
 *
 * بنبعت مصفوفة الدوران والانحراف المغناطيسي، والاتجاه نفسه بيتحسب في Dart (forwardHeading في
 * lib/qibla/qibla.dart) عشان يشتغل والموبايل نايم على كفّك أو واقف قدام وشّك.
 */
object Compass {
    private const val CHANNEL = "kashef/compass"

    fun register(ctx: Context, engine: FlutterEngine) {
        val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        EventChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setStreamHandler(object : EventChannel.StreamHandler {
            private var listener: SensorEventListener? = null

            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val rot = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
                    ?: sm.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
                val acc = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                val mag = sm.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
                if (rot == null && (acc == null || mag == null)) {
                    events.error("no_sensor", null, null)
                    return
                }
                val args = arguments as? Map<*, *>
                val lat = (args?.get("lat") as? Number)?.toFloat() ?: 0f
                val lng = (args?.get("lng") as? Number)?.toFloat() ?: 0f
                // الفرق بين الشمال المغناطيسي والحقيقي في المكان ده
                val declination = GeomagneticField(lat, lng, 0f, System.currentTimeMillis()).declination

                val r = FloatArray(9)
                val g = FloatArray(3)
                val m = FloatArray(3)
                var hasG = false
                var hasM = false
                var accuracy = SensorManager.SENSOR_STATUS_ACCURACY_HIGH
                var last = 0L

                val l = object : SensorEventListener {
                    override fun onSensorChanged(e: SensorEvent) {
                        when (e.sensor.type) {
                            Sensor.TYPE_ROTATION_VECTOR, Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR ->
                                SensorManager.getRotationMatrixFromVector(r, e.values)
                            Sensor.TYPE_ACCELEROMETER -> {
                                System.arraycopy(e.values, 0, g, 0, 3)
                                hasG = true
                                if (rot != null || !hasM) return
                                if (!SensorManager.getRotationMatrix(r, null, g, m)) return
                            }
                            Sensor.TYPE_MAGNETIC_FIELD -> {
                                System.arraycopy(e.values, 0, m, 0, 3)
                                hasM = true
                                if (rot != null || !hasG) return
                                if (!SensorManager.getRotationMatrix(r, null, g, m)) return
                            }
                            else -> return
                        }
                        val now = SystemClock.elapsedRealtime()
                        if (now - last < 40) return
                        last = now
                        // الحساب نفسه في lib/qibla/qibla.dart (forwardHeading) عشان يبقى متجرّب هناك
                        events.success(mapOf(
                            "r" to r.map { it.toDouble() },
                            "declination" to declination.toDouble(),
                            "accuracy" to accuracy,
                        ))
                    }

                    override fun onAccuracyChanged(s: Sensor, a: Int) {
                        // دقّة المغناطيس هي اللي بتقول البوصلة محتاجة ضبط ولا لأ
                        if (s.type == Sensor.TYPE_MAGNETIC_FIELD) accuracy = a
                    }
                }
                if (rot != null) {
                    sm.registerListener(l, rot, SensorManager.SENSOR_DELAY_GAME)
                } else {
                    sm.registerListener(l, acc, SensorManager.SENSOR_DELAY_GAME)
                }
                if (mag != null) sm.registerListener(l, mag, SensorManager.SENSOR_DELAY_UI)
                listener = l
            }

            override fun onCancel(arguments: Any?) {
                listener?.let { sm.unregisterListener(it) }
                listener = null
            }
        })
    }
}
