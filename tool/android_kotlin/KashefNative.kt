package com.kashefaldurar.kashef_aldurar

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.location.Geocoder
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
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
    // إشعار الأذان وهو شغال: من غير صوت، لأن الصوت نفسه من AdhanService
    const val CH_ADHAN_PLAY = "kashef_adhan_play"
    const val KEY_SILENT = "pr_silent"
    const val ACTION_TEST_ADHAN = "com.kashefaldurar.kashef_aldurar.TEST_ADHAN"
    const val KEY_VOICE = "pr_voice"
    const val KEY_STOP_LABEL = "pr_stop_label"
    const val KEY_VOICE_CHANNEL = "pr_voice_channel"
    const val ACTION_STOP_ADHAN = "com.kashefaldurar.kashef_aldurar.STOP_ADHAN"
    private var previewPlayer: MediaPlayer? = null

    /** صوت أذان رفعه المستخدم من موبايله: نسخة منه في ملفات التطبيق، محدش يشوفها غيره */
    const val CUSTOM_VOICE = "custom"
    private const val REQ_PICK_ADHAN = 4041
    private const val MAX_CUSTOM_BYTES = 20L * 1024 * 1024
    private var pendingPick: MethodChannel.Result? = null

    fun customFile(c: Context) = File(c.filesDir, "custom_adhan")

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun register(activity: Activity, engine: FlutterEngine) {
        val ctx = activity.applicationContext
        createChannels(ctx)
        Compass.register(ctx, engine)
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
                        val adhkarS = call.argument<Boolean>("adhkarSalawat") ?: false
                        val adhkarTitles = JSONObject((call.argument<Map<String, String>>("adhkarTitles") ?: emptyMap<String, String>()) as Map<*, *>)
                        val adhkarBodies = JSONObject((call.argument<Map<String, String>>("adhkarBodies") ?: emptyMap<String, String>()) as Map<*, *>)
                        val remind = call.argument<Boolean>("prayerReminders") ?: false
                        prefs(ctx).edit()
                            .putString(PrayerAlarms.KEY_DAYS, days.toString())
                            .putString(PrayerAlarms.KEY_NAMES, names.toString())
                            .putString(PrayerAlarms.KEY_PLACE, call.argument<String>("place") ?: "")
                            .putString(PrayerAlarms.KEY_TITLE, call.argument<String>("alertTitle") ?: "")
                            .putString(KEY_VOICE, call.argument<String>("voice") ?: "system")
                            .putString(KEY_STOP_LABEL, call.argument<String>("stopLabel") ?: "")
                            .putString(KEY_VOICE_CHANNEL, call.argument<String>("voiceChannelName") ?: "")
                            .putBoolean(PrayerAlarms.KEY_ALERTS, alerts)
                            .putBoolean(KEY_SILENT, call.argument<Boolean>("adhanInSilent") ?: false)
                            .putBoolean(PrayerAlarms.KEY_PINNED, pinned)
                            .putBoolean(PrayerAlarms.KEY_ADHKAR_M, adhkarM)
                            .putBoolean(PrayerAlarms.KEY_ADHKAR_E, adhkarE)
                            .putBoolean(PrayerAlarms.KEY_ADHKAR_S, adhkarS)
                            .putString(PrayerAlarms.KEY_ADHKAR_TITLES, adhkarTitles.toString())
                            .putString(PrayerAlarms.KEY_ADHKAR_BODIES, adhkarBodies.toString())
                            .putBoolean(PrayerAlarms.KEY_REMIND, remind)
                            .putBoolean(PrayerAlarms.KEY_PRE_VOICE, call.argument<Boolean>("reminderVoice") ?: true)
                            .putString(PrayerAlarms.KEY_SW_SOUND, call.argument<String>("salawatSound") ?: "notif")
                            .putString(PrayerAlarms.KEY_SW_LABEL, call.argument<String>("salawatChannelName") ?: "")
                            .apply()
                        // الإذن بيتطلب بس لما المستخدم يشغّل حاجة محتاجاه، مش أول ما التطبيق يفتح
                        if (alerts || pinned || adhkarM || adhkarE || adhkarS || remind) askNotificationPermission(activity)
                        PrayerAlarms.refresh(ctx)
                        result.success(true)
                    }
                    "setTasbeehWidget" -> {
                        prefs(ctx).edit()
                            .putLong(TasbeehWidgetProvider.KEY_MINE, (call.argument<Number>("mine") ?: 0).toLong())
                            .putLong(TasbeehWidgetProvider.KEY_ALL, (call.argument<Number>("all") ?: 0).toLong())
                            .putString(TasbeehWidgetProvider.KEY_LABEL, call.argument<String>("label") ?: "")
                            .putString(TasbeehWidgetProvider.KEY_SUB, call.argument<String>("sub") ?: "")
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
                    "previewAdhan" -> {
                        result.success(preview(ctx, call.argument<String>("raw") ?: ""))
                    }
                    "pickAdhanFile" -> {
                        pendingPick?.success(null)
                        pendingPick = result
                        val i = Intent(Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("audio/*")
                        try {
                            activity.startActivityForResult(i, REQ_PICK_ADHAN)
                        } catch (_: Exception) {
                            pendingPick = null
                            result.success(mapOf("error" to "no_picker"))
                        }
                    }
                    "deleteCustomAdhan" -> {
                        customFile(ctx).delete()
                        result.success(true)
                    }
                    "stopAdhanPreview" -> {
                        stopPreview()
                        result.success(true)
                    }
                    "adhanStatus" -> {
                        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val pm = ctx.getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(mapOf(
                            "exact" to (Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()),
                            "battery" to pm.isIgnoringBatteryOptimizations(ctx.packageName),
                            "notifications" to NotificationManagerCompat.from(ctx).areNotificationsEnabled(),
                        ))
                    }
                    "openExactAlarmSettings" -> {
                        if (Build.VERSION.SDK_INT >= 31) {
                            openSettings(activity, Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:${ctx.packageName}")))
                        }
                        result.success(true)
                    }
                    "openAppSettings" -> {
                        openSettings(activity, Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${ctx.packageName}")))
                        result.success(true)
                    }
                    "openNotificationSettings" -> {
                        val i = if (Build.VERSION.SDK_INT >= 26) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName)
                        } else {
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${ctx.packageName}"))
                        }
                        openSettings(activity, i)
                        result.success(true)
                    }
                    "testAdhan" -> {
                        val secs = (call.argument<Number>("seconds") ?: 30).toLong()
                        PrayerAlarms.scheduleTest(ctx, System.currentTimeMillis() + secs * 1000,
                            call.argument<String>("title") ?: "", call.argument<String>("body") ?: "")
                        askNotificationPermission(activity)
                        result.success(true)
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
        val play = NotificationChannel(CH_ADHAN_PLAY, if (ar) "الأذان وهو يعمل" else "Adhan playing", NotificationManager.IMPORTANCE_HIGH)
        play.setSound(null, null)
        play.enableVibration(false)
        play.lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
        nm.createNotificationChannel(play)
        nm.createNotificationChannel(NotificationChannel(CH_PINNED, if (ar) "مواقيت الصلاة الثابتة" else "Prayer bar", NotificationManager.IMPORTANCE_LOW))
    }

    /** رقم المورد في res/raw، أو 0 لو الصوت مش في النسخة دي (البناء ماقدرش ينزّله) */
    fun rawId(c: Context, raw: String): Int =
        if (raw.matches(Regex("(adhan|remind|salawat)_[a-z0-9_]+"))) c.resources.getIdentifier(raw, "raw", c.packageName) else 0

    /** الصوت موجود فعلًا: تسجيل في res/raw، أو ملف المستخدم لو اختار صوته */
    fun hasVoice(c: Context, voice: String): Boolean =
        if (voice == CUSTOM_VOICE) customFile(c).length() > 0 else rawId(c, voice) != 0

    /** مشغّل جاهز للصوت (من res/raw أو ملف المستخدم)، أو null لو مش موجود أو مايشتغلش */
    fun player(c: Context, voice: String, attrs: AudioAttributes): MediaPlayer? {
        return try {
            if (voice == CUSTOM_VOICE) {
                val f = customFile(c)
                if (f.length() == 0L) return null
                MediaPlayer().apply {
                    setAudioAttributes(attrs)
                    setDataSource(f.absolutePath)
                    prepare()
                }
            } else {
                val id = rawId(c, voice)
                if (id == 0) null else MediaPlayer.create(c, id, attrs, 0)
            }
        } catch (_: Exception) {
            null
        }
    }

    /**
     * قناة إشعار بصوت ثابت من res/raw (تذكير «اقتربت صلاة …» أو «صلّوا على النبي»).
     * أندرويد بيثبّت صوت القناة أول ما تتعمل، فكل صوت ليه قناة. لو الصوت مش موجود: القناة العادية.
     */
    fun soundChannel(c: Context, raw: String, label: String): String {
        val id = rawId(c, raw)
        if (id == 0) return CH_GENERAL
        val channel = "kashef_${raw}_v1"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = c.getSystemService(NotificationManager::class.java) ?: return CH_GENERAL
            if (nm.getNotificationChannel(channel) == null) {
                val ch = NotificationChannel(channel, label.ifEmpty { raw }, NotificationManager.IMPORTANCE_DEFAULT)
                // صوت إشعار: بيحترم الصامت
                ch.setSound(Uri.parse("android.resource://${c.packageName}/$id"),
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build())
                nm.createNotificationChannel(ch)
            }
        }
        return channel
    }

    /** نتيجة اختيار ملف صوت الأذان (MainActivity بتبعتها هنا) */
    fun onActivityResult(a: Activity, requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQ_PICK_ADHAN) return false
        val result = pendingPick ?: return true
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return true
        }
        val ctx = a.applicationContext
        val main = Handler(Looper.getMainLooper())
        Thread {
            val out = try {
                importCustom(ctx, uri)
            } catch (_: Exception) {
                mapOf("error" to "not_audio")
            }
            main.post { result.success(out) }
        }.start()
        return true
    }

    /** بننسخ الملف لملفات التطبيق، ونتأكد إنه صوت بيشتغل قبل ما نستبدل القديم */
    private fun importCustom(c: Context, uri: Uri): Map<String, Any?> {
        var name = "audio"
        var size = -1L
        c.contentResolver.query(uri, null, null, null, null)?.use { cur ->
            if (cur.moveToFirst()) {
                val n = cur.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val s = cur.getColumnIndex(OpenableColumns.SIZE)
                if (n >= 0) name = cur.getString(n) ?: name
                if (s >= 0 && !cur.isNull(s)) size = cur.getLong(s)
            }
        }
        if (size > MAX_CUSTOM_BYTES) return mapOf("error" to "too_big")
        val tmp = File(c.filesDir, "custom_adhan.tmp")
        c.contentResolver.openInputStream(uri)?.use { input ->
            tmp.outputStream().use { output ->
                val buf = ByteArray(64 * 1024)
                var total = 0L
                while (true) {
                    val r = input.read(buf)
                    if (r < 0) break
                    total += r
                    if (total > MAX_CUSTOM_BYTES) {
                        output.close()
                        tmp.delete()
                        return mapOf("error" to "too_big")
                    }
                    output.write(buf, 0, r)
                }
            }
        } ?: return mapOf("error" to "not_audio")
        val ms = try {
            MediaPlayer().run {
                setDataSource(tmp.absolutePath)
                prepare()
                val d = duration
                release()
                d
            }
        } catch (_: Exception) {
            -1
        }
        if (ms <= 0) {
            tmp.delete()
            return mapOf("error" to "not_audio")
        }
        val dest = customFile(c)
        dest.delete()
        if (!tmp.renameTo(dest)) {
            tmp.copyTo(dest, overwrite = true)
            tmp.delete()
        }
        return mapOf("name" to name.substringBeforeLast('.').take(60), "ms" to ms)
    }

    /**
     * قناة الإشعارات بتاعة صوت الأذان المختار. أندرويد بيثبّت صوت القناة أول ما تتعمل ومابيسمحش
     * بتغييره بعد كده، فكل صوت ليه قناة لوحده (نفس طريقة «أذكاري»). لو الصوت مش موجود: القناة العادية.
     */
    fun adhanChannel(c: Context): String {
        val p = prefs(c)
        val raw = p.getString(KEY_VOICE, "system") ?: "system"
        val id = rawId(c, raw)
        if (id == 0) return CH_ADHAN
        val channel = "kashef_${raw}_v1"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = c.getSystemService(NotificationManager::class.java) ?: return CH_ADHAN
            if (nm.getNotificationChannel(channel) == null) {
                val label = p.getString(KEY_VOICE_CHANNEL, "") ?: ""
                val ch = NotificationChannel(channel, if (label.isEmpty()) "Adhan" else label, NotificationManager.IMPORTANCE_HIGH)
                // صوت إشعار مش منبّه: بيحترم الصامت، فمايرنّش في المسجد ولا في اجتماع
                ch.setSound(Uri.parse("android.resource://${c.packageName}/$id"),
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build())
                nm.createNotificationChannel(ch)
            }
        }
        return channel
    }

    /** إشعار الأذان بالصوت المختار، ومعاه زرار «إيقاف الأذان» (إلغاء الإشعار بيوقّف صوته) */
    fun showAdhan(c: Context, id: Int, title: String, body: String) {
        val p = prefs(c)
        val channel = adhanChannel(c)
        val stop = PendingIntent.getBroadcast(c, 2, Intent(c, PrayerReceiver::class.java).setAction(ACTION_STOP_ADHAN),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val b = NotificationCompat.Builder(c, channel)
            .setSmallIcon(R.drawable.ic_stat_kashef)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(PrayerAlarms.openApp(c))
            .setAutoCancel(true)
        if (channel != CH_ADHAN) {
            val label = p.getString(KEY_STOP_LABEL, "") ?: ""
            b.addAction(0, if (label.isEmpty()) "Stop" else label, stop)
            // قبل أندرويد 8 الصوت بيتحدد على الإشعار نفسه مش القناة
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                b.setSound(Uri.parse("android.resource://${c.packageName}/${rawId(c, p.getString(KEY_VOICE, "") ?: "")}"))
            }
        }
        try {
            NotificationManagerCompat.from(c).notify(id, b.build())
        } catch (_: SecurityException) {
            // المستخدم رافض الإشعارات
        }
    }

    fun stopLabel(c: Context): String = prefs(c).getString(KEY_STOP_LABEL, "")?.ifEmpty { null } ?: "Stop"

    /** بعض الموبايلات مافيهاش صفحة الإعدادات المطلوبة: نفتح صفحة التطبيق بدلها */
    private fun openSettings(a: Activity, i: Intent) {
        try {
            a.startActivity(i)
        } catch (_: Exception) {
            try {
                a.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${a.packageName}")))
            } catch (_: Exception) {
            }
        }
    }

    private fun preview(c: Context, raw: String): Int? {
        stopPreview()
        val mp = player(c, raw, AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()) ?: return null
        previewPlayer = mp
        mp.setOnCompletionListener { stopPreview() }
        mp.start()
        return mp.duration
    }

    private fun stopPreview() {
        previewPlayer?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        previewPlayer = null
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
