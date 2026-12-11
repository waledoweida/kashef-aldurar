package com.kashefaldurar.kashef_aldurar

import android.Manifest
import android.content.ActivityNotFoundException
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.location.Geocoder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

/**
 * الجسر بين فلاتر وأندرويد (lib/services/native.dart).
 * فلاتر بيبعت البيانات ويتحفظ هنا في SharedPreferences خاصة بأندرويد، عشان المنبهات والويدجت
 * والإشعار الثابت يقدروا يشتغلوا منها والتطبيق مقفول أو بعد إعادة تشغيل الموبايل.
 */
object KashefNative {
    private const val CHANNEL = "kashef/native"
    const val PREFS = "kashef_native"
    const val CH_GENERAL = "kashef_general"
    const val CH_ADHAN = "kashef_adhan"
    const val CH_PINNED = "kashef_pinned"

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun register(activity: Activity, engine: FlutterEngine) {
        val ctx = activity.applicationContext
        createChannels(ctx)
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "setPrayerData" -> {
                        val days = JSONArray()
                        @Suppress("UNCHECKED_CAST")
                        val list = call.argument<List<Map<String, Any>>>("days") ?: emptyList()
                        for (d in list) {
                            val o = JSONObject()
                            for ((k, v) in d) o.put(k, (v as Number).toLong())
                            days.put(o)
                        }
                        val names = JSONObject((call.argument<Map<String, String>>("names") ?: emptyMap<String, String>()) as Map<*, *>)
                        val alerts = call.argument<Boolean>("alerts") ?: false
                        val pinned = call.argument<Boolean>("pinned") ?: false
                        val adhkarM = call.argument<Boolean>("adhkarMorning") ?: false
                        val adhkarE = call.argument<Boolean>("adhkarEvening") ?: false
                        val adhkarTitles = JSONObject((call.argument<Map<String, String>>("adhkarTitles") ?: emptyMap<String, String>()) as Map<*, *>)
                        prefs(ctx).edit()
                            .putString(PrayerAlarms.KEY_DAYS, days.toString())
                            .putString(PrayerAlarms.KEY_NAMES, names.toString())
                            .putString(PrayerAlarms.KEY_PLACE, call.argument<String>("place") ?: "")
                            .putString(PrayerAlarms.KEY_TITLE, call.argument<String>("alertTitle") ?: "")
                            .putBoolean(PrayerAlarms.KEY_ALERTS, alerts)
                            .putBoolean(PrayerAlarms.KEY_PINNED, pinned)
                            .putBoolean(PrayerAlarms.KEY_ADHKAR_M, adhkarM)
                            .putBoolean(PrayerAlarms.KEY_ADHKAR_E, adhkarE)
                            .putString(PrayerAlarms.KEY_ADHKAR_TITLES, adhkarTitles.toString())
                            .apply()
                        // الإذن بيتطلب بس لما المستخدم يشغّل حاجة محتاجاه، مش أول ما التطبيق يفتح
                        if (alerts || pinned || adhkarM || adhkarE) askNotificationPermission(activity)
                        PrayerAlarms.refresh(ctx)
                        result.success(true)
                    }
                    "setTasbeehWidget" -> {
                        prefs(ctx).edit()
                            .putLong(TasbeehWidgetProvider.KEY_MINE, (call.argument<Number>("mine") ?: 0).toLong())
                            .putLong(TasbeehWidgetProvider.KEY_ALL, (call.argument<Number>("all") ?: 0).toLong())
                            .putString(TasbeehWidgetProvider.KEY_LABEL, call.argument<String>("label") ?: "")
                            .apply()
                        TasbeehWidgetProvider.updateAll(ctx)
                        result.success(true)
                    }
                    "showNotification" -> {
                        show(ctx, CH_GENERAL, (System.currentTimeMillis() % 100000).toInt(),
                            call.argument<String>("title") ?: "", call.argument<String>("body") ?: "")
                        result.success(true)
                    }
                    "shareText" -> {
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, call.argument<String>("text") ?: "")
                            call.argument<String>("subject")?.let { putExtra(Intent.EXTRA_SUBJECT, it) }
                        }
                        activity.startActivity(Intent.createChooser(send, null))
                        result.success(true)
                    }
                    "openFile" -> {
                        // كتاب محمّل في فولدر التطبيق: بنفتحه في تطبيق الـ PDF اللي على الموبايل
                        val path = call.argument<String>("path") ?: ""
                        val mime = call.argument<String>("mime") ?: "application/pdf"
                        val file = java.io.File(path)
                        val filesRoot = java.io.File(ctx.applicationInfo.dataDir).canonicalPath
                        if (!file.exists() || !file.canonicalPath.startsWith(filesRoot)) {
                            result.success(false)
                        } else {
                            val uri = FileProvider.getUriForFile(ctx, ctx.packageName + ".files", file)
                            val view = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, mime)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            try {
                                activity.startActivity(view)
                                result.success(true)
                            } catch (e: ActivityNotFoundException) {
                                result.success(false)
                            }
                        }
                    }
                    "vibrate" -> {
                        vibrate(ctx, (call.argument<Number>("ms") ?: 30).toLong())
                        result.success(true)
                    }
                    "placeName" -> {
                        val lat = call.argument<Double>("lat") ?: 0.0
                        val lng = call.argument<Double>("lng") ?: 0.0
                        // Geocoder بيكلّم الشبكة أحيانًا، فمايتنادىش على الـ main thread
                        Thread {
                            val out = placeName(ctx, lat, lng)
                            Handler(Looper.getMainLooper()).post { result.success(out) }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("native", e.message, null)
            }
        }
    }

    fun createChannels(c: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = c.getSystemService(NotificationManager::class.java) ?: return
        val ar = Locale.getDefault().language == "ar"
        nm.createNotificationChannel(NotificationChannel(CH_GENERAL, if (ar) "تنبيهات عامة" else "General", NotificationManager.IMPORTANCE_DEFAULT))
        nm.createNotificationChannel(NotificationChannel(CH_ADHAN, if (ar) "الأذان" else "Adhan", NotificationManager.IMPORTANCE_HIGH))
        // الإشعار الثابت بأهمية قليلة عشان مايعملش صوت كل ما يتحدّث
        nm.createNotificationChannel(NotificationChannel(CH_PINNED, if (ar) "مواقيت الصلاة الثابتة" else "Prayer bar", NotificationManager.IMPORTANCE_LOW))
    }

    private fun askNotificationPermission(a: Activity) {
        if (Build.VERSION.SDK_INT < 33) return
        if (a.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) return
        a.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4040)
    }

    fun show(c: Context, channel: String, id: Int, title: String, body: String) {
        val n = NotificationCompat.Builder(c, channel)
            .setSmallIcon(R.drawable.ic_stat_kashef)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(PrayerAlarms.openApp(c))
            .setAutoCancel(true)
            .build()
        try {
            NotificationManagerCompat.from(c).notify(id, n)
        } catch (_: SecurityException) {
            // المستخدم رافض الإشعارات: مفيش حاجة نعملها
        }
    }

    private fun vibrate(c: Context, ms: Long) {
        @Suppress("DEPRECATION")
        val v = c.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
        if (Build.VERSION.SDK_INT >= 26) v.vibrate(VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE))
        else @Suppress("DEPRECATION") v.vibrate(ms)
    }

    private fun placeName(c: Context, lat: Double, lng: Double): Map<String, String?>? {
        return try {
            @Suppress("DEPRECATION")
            val list = Geocoder(c, Locale.getDefault()).getFromLocation(lat, lng, 1)
            val a = list?.firstOrNull() ?: return null
            mapOf("locality" to a.locality, "admin" to a.adminArea, "country" to a.countryCode)
        } catch (_: Exception) {
            null
        }
    }
}
