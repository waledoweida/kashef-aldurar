package com.kashefaldurar.kashef_aldurar

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * منبّه الأذان والإشعار الثابت وويدجت المواقيت.
 * بنجدول منبّه واحد بس (للصلاة الجاية)، ولما يرن بيجدول اللي بعدها. ده أخف على البطارية
 * من 35 منبّه، وبيضمن إن أي تغيير في المكان أو الطريقة بيتطبق على طول.
 */
object PrayerAlarms {
    const val KEY_DAYS = "pr_days"
    const val KEY_NAMES = "pr_names"
    const val KEY_PLACE = "pr_place"
    const val KEY_TITLE = "pr_title"
    const val KEY_ALERTS = "pr_alerts"
    const val KEY_PINNED = "pr_pinned"
    const val KEY_ADHKAR_M = "adhkar_m"
    const val KEY_ADHKAR_E = "adhkar_e"
    const val KEY_ADHKAR_S = "adhkar_s"
    const val KEY_REMIND = "pr_remind"
    const val KEY_ADHKAR_BODIES = "adhkar_bodies"
    // صوت التذكير قبل الأذان «اقتربت صلاة …» (true) أو صوت الإشعارات العادي
    const val KEY_PRE_VOICE = "pr_pre_voice"
    // صوت إشعار الصلاة على النبي: notif (العادي) أو voice («صلّوا على النبي») أو tone (النغمة)
    const val KEY_SW_SOUND = "sw_sound"
    const val KEY_SW_LABEL = "sw_label"
    private const val KEY_ADHKAR_LAST = "adhkar_last"
    const val KEY_ADHKAR_TITLES = "adhkar_titles"
    const val ACTION_FIRE = "com.kashefaldurar.kashef_aldurar.PRAYER_FIRE"
    private const val PINNED_ID = 7070
    const val ADHAN_ID = 7071
    private const val ADHKAR_M_ID = 7072
    private const val ADHKAR_E_ID = 7073
    private const val ADHKAR_S_ID = 7074
    private const val PRE_ID = 7080
    private const val POST_ID = 7090

    // تذكير الأذكار: الصباح بعد الفجر بنص ساعة، والمساء بعد العصر بربع ساعة
    private const val MORNING_AFTER_FAJR = 30 * 60_000L
    private const val EVENING_AFTER_ASR = 15 * 60_000L
    private val MAIN = listOf("fajr", "dhuhr", "asr", "maghrib", "isha")

    class Next(val key: String, val at: Long)

    fun next(c: Context, after: Long = System.currentTimeMillis()): Next? {
        val days = try { JSONArray(KashefNative.prefs(c).getString(KEY_DAYS, "[]")) } catch (_: Exception) { JSONArray() }
        for (i in 0 until days.length()) {
            val d = days.getJSONObject(i)
            for (k in MAIN) {
                val t = d.optLong(k, 0)
                if (t > after) return Next(k, t)
            }
        }
        return null
    }

    /**
     * كل التذكيرات المفعّلة في الأيام المحفوظة مترتبة بالوقت: أذكار الصباح والمساء، والصلاة على النبي
     * (salawat وsalawat_1 ... لو أكتر من مرة في اليوم)، وقبل الأذان وبعده (pre_الصلاة وpost_الصلاة).
     * أوقات الصلاة على النبي وقبل وبعد الصلاة بتوصل جاهزة من Dart.
     */
    private fun allAdhkar(c: Context): List<Next> {
        val p = KashefNative.prefs(c)
        val m = p.getBoolean(KEY_ADHKAR_M, false)
        val e = p.getBoolean(KEY_ADHKAR_E, false)
        val s = p.getBoolean(KEY_ADHKAR_S, false)
        val r = p.getBoolean(KEY_REMIND, false)
        if (!m && !e && !s && !r) return emptyList()
        val days = try { JSONArray(p.getString(KEY_DAYS, "[]")) } catch (_: Exception) { JSONArray() }
        val list = mutableListOf<Next>()
        for (i in 0 until days.length()) {
            val d = days.getJSONObject(i)
            if (m && d.optLong("fajr", 0) > 0) list.add(Next("morning", d.getLong("fajr") + MORNING_AFTER_FAJR))
            if (e && d.optLong("asr", 0) > 0) list.add(Next("evening", d.getLong("asr") + EVENING_AFTER_ASR))
            for (k in d.keys()) {
                val t = d.optLong(k, 0)
                if (t <= 0) continue
                if (s && (k == "salawat" || k.startsWith("salawat_"))) list.add(Next("salawat", t))
                else if (r && (k.startsWith("pre_") || k.startsWith("post_"))) list.add(Next(k, t))
            }
        }
        return list.sortedBy { it.at }
    }

    /** أقرب تذكير مفعّل بعد [after] (null لو كلهم مقفولين) */
    fun nextAdhkar(c: Context, after: Long = System.currentTimeMillis()): Next? =
        allAdhkar(c).firstOrNull { it.at > after }

    private fun adhkarText(c: Context, key: String, kind: String): String =
        try { JSONObject(KashefNative.prefs(c).getString(key, "{}")!!).optString(kind, "") } catch (_: Exception) { "" }

    /** القناة (يعني الصوت) بتاعة كل تذكير */
    private fun channelFor(c: Context, kind: String): String {
        val p = KashefNative.prefs(c)
        return when {
            kind.startsWith("pre_") && p.getBoolean(KEY_PRE_VOICE, true) -> {
                val prayer = kind.removePrefix("pre_")
                KashefNative.soundChannel(c, "remind_$prayer", adhkarText(c, KEY_ADHKAR_TITLES, "ch_pre_$prayer"))
            }
            kind == "salawat" -> when (p.getString(KEY_SW_SOUND, "notif")) {
                "voice" -> KashefNative.soundChannel(c, "salawat_short", p.getString(KEY_SW_LABEL, "") ?: "")
                "tone" -> KashefNative.soundChannel(c, "salawat_tone", p.getString(KEY_SW_LABEL, "") ?: "")
                else -> KashefNative.CH_GENERAL
            }
            else -> KashefNative.CH_GENERAL
        }
    }

    fun name(c: Context, key: String): String =
        try { JSONObject(KashefNative.prefs(c).getString(KEY_NAMES, "{}")!!).optString(key, key) } catch (_: Exception) { key }

    fun openApp(c: Context): PendingIntent {
        val i = c.packageManager.getLaunchIntentForPackage(c.packageName) ?: Intent()
        return PendingIntent.getActivity(c, 0, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    private fun firePending(c: Context): PendingIntent =
        PendingIntent.getBroadcast(c, 1, Intent(c, PrayerReceiver::class.java).setAction(ACTION_FIRE),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    /** بيتنادى بعد أي تغيير، ومن المنبّه نفسه، وبعد إعادة التشغيل */
    fun refresh(c: Context) {
        val p = KashefNative.prefs(c)
        val n = next(c)
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.cancel(firePending(c))
        val alerts = p.getBoolean(KEY_ALERTS, false)
        val prayerAt = if ((alerts || p.getBoolean(KEY_PINNED, false)) && n != null) n.at else null
        // منبّه واحد برضه: لأقرب حاجة فيهم (صلاة أو تذكير)
        val at = listOfNotNull(prayerAt, nextAdhkar(c)?.at).minOrNull()
        if (at != null) schedule(c, am, at, firePending(c), adhan = alerts && at == prayerAt)
        updatePinned(c, n)
        PrayerWidgetProvider.updateAll(c)
    }

    /**
     * الأذان نفسه بمنبّه «ساعة منبّه» (setAlarmClock): ده النوع اللي أندرويد بيصحّي الموبايل عليه في
     * نفس الثانية حتى في وضع توفير الطاقة، ومش بيتأجل زي المنبّهات العادية (اللي في Doze ممكن تتأخر
     * لحد 9 دقايق لو في منبّه تاني قبلها، زي تذكير قبل الأذان). عيبه أيقونة المنبّه فوق في الشريط.
     * التذكيرات بمنبّه دقيق عادي. ولو إذن المنبّه الدقيق مقفول (أندرويد 12+) مفيش غير العادي.
     */
    private fun schedule(c: Context, am: AlarmManager, at: Long, pi: PendingIntent, adhan: Boolean) {
        val exact = Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()
        try {
            when {
                exact && adhan -> am.setAlarmClock(AlarmManager.AlarmClockInfo(at, openApp(c)), pi)
                exact -> am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                else -> am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            }
        } catch (_: SecurityException) {
            // الإذن اتسحب بين الفحص والجدولة
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    private fun updatePinned(c: Context, n: Next?) {
        val nm = NotificationManagerCompat.from(c)
        if (!KashefNative.prefs(c).getBoolean(KEY_PINNED, false) || n == null) {
            nm.cancel(PINNED_ID)
            return
        }
        val place = KashefNative.prefs(c).getString(KEY_PLACE, "") ?: ""
        val time = SimpleDateFormat("h:mm a", Locale.getDefault()).format(Date(n.at))
        val b = NotificationCompat.Builder(c, KashefNative.CH_PINNED)
            .setSmallIcon(R.drawable.ic_stat_kashef)
            .setContentTitle("${name(c, n.key)} • $time")
            .setContentText(place)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setWhen(n.at)
            // العدّ التنازلي بيعدّه أندرويد نفسه، فمش محتاجين نحدّث الإشعار كل دقيقة
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setContentIntent(openApp(c))
        try {
            nm.notify(PINNED_ID, b.build())
        } catch (_: SecurityException) {
        }
    }

    private fun testPending(c: Context, title: String, body: String): PendingIntent =
        PendingIntent.getBroadcast(c, 4, Intent(c, PrayerReceiver::class.java).setAction(KashefNative.ACTION_TEST_ADHAN)
            .putExtra(AdhanService.EXTRA_TITLE, title).putExtra(AdhanService.EXTRA_BODY, body),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    /** «تجربة الأذان»: نفس نوع المنبّه ونفس طريقة التشغيل بتاعة وقت الصلاة بالظبط */
    fun scheduleTest(c: Context, at: Long, title: String, body: String) {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        schedule(c, am, at, testPending(c, title, body), adhan = true)
    }

    fun onFire(c: Context) {
        val p = KashefNative.prefs(c)
        // الصلاة اللي لسه داخلة: أقرب صلاة بعد (دلوقتي - دقيقتين)
        val due = next(c, System.currentTimeMillis() - 120_000)
        if (p.getBoolean(KEY_ALERTS, false) && due != null && due.at <= System.currentTimeMillis() + 60_000) {
            val title = "${p.getString(KEY_TITLE, "")} ${name(c, due.key)}".trim()
            AdhanService.start(c, title, p.getString(KEY_PLACE, "") ?: "")
        }
        // كل تذكير وقته جه (ممكن اتنين في نفس الدقيقة لو المستخدم اختار وقت قريب من أذكار الصباح أو المساء)
        // KEY_ADHKAR_LAST: آخر تذكير اتعرض، عشان تذكيرين بينهم دقيقة ونص مايطلعش الأول مرتين
        val now = System.currentTimeMillis()
        val from = maxOf(now - 120_000, p.getLong(KEY_ADHKAR_LAST, 0))
        val dueAdhkar = allAdhkar(c).filter { it.at > from && it.at <= now + 60_000 }
        if (dueAdhkar.isNotEmpty()) p.edit().putLong(KEY_ADHKAR_LAST, dueAdhkar.last().at).apply()
        for (a in dueAdhkar) {
            val id = when {
                a.key == "morning" -> ADHKAR_M_ID
                a.key == "evening" -> ADHKAR_E_ID
                a.key.startsWith("pre_") -> PRE_ID + MAIN.indexOf(a.key.removePrefix("pre_")).coerceAtLeast(0)
                a.key.startsWith("post_") -> POST_ID + MAIN.indexOf(a.key.removePrefix("post_")).coerceAtLeast(0)
                else -> ADHKAR_S_ID
            }
            val title = adhkarText(c, KEY_ADHKAR_TITLES, a.key)
            if (title.isEmpty()) continue
            KashefNative.show(c, channelFor(c, a.key), id, title, adhkarText(c, KEY_ADHKAR_BODIES, a.key))
        }
        refresh(c)
    }
}

class PrayerReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        KashefNative.createChannels(c)
        when (intent.action) {
            PrayerAlarms.ACTION_FIRE -> PrayerAlarms.onFire(c)
            KashefNative.ACTION_TEST_ADHAN -> AdhanService.start(c,
                intent.getStringExtra(AdhanService.EXTRA_TITLE) ?: "", intent.getStringExtra(AdhanService.EXTRA_BODY) ?: "")
            // «إيقاف الأذان» من إشعار صوت الإشعارات: إلغاء الإشعار بيوقّف صوته
            KashefNative.ACTION_STOP_ADHAN -> NotificationManagerCompat.from(c).cancel(PrayerAlarms.ADHAN_ID)
            else -> PrayerAlarms.refresh(c)
        }
    }
}

class PrayerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = updateAll(c)

    companion object {
        fun updateAll(c: Context) {
            val m = AppWidgetManager.getInstance(c)
            val ids = m.getAppWidgetIds(ComponentName(c, PrayerWidgetProvider::class.java))
            if (ids.isEmpty()) return
            val n = PrayerAlarms.next(c)
            val v = RemoteViews(c.packageName, R.layout.widget_prayer)
            v.setTextViewText(R.id.wp_place, KashefNative.prefs(c).getString(PrayerAlarms.KEY_PLACE, "") ?: "")
            if (n != null) {
                v.setTextViewText(R.id.wp_name, PrayerAlarms.name(c, n.key))
                v.setTextViewText(R.id.wp_time, SimpleDateFormat("h:mm a", Locale.getDefault()).format(Date(n.at)))
                // الكرونومتر بيعدّ لوحده من غير تحديثات من التطبيق
                v.setChronometer(R.id.wp_count, SystemClock.elapsedRealtime() + (n.at - System.currentTimeMillis()), null, true)
                if (Build.VERSION.SDK_INT >= 24) v.setChronometerCountDown(R.id.wp_count, true)
            }
            v.setOnClickPendingIntent(R.id.wp_root, PrayerAlarms.openApp(c))
            m.updateAppWidget(ids, v)
        }
    }
}

class TasbeehWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = updateAll(c)

    companion object {
        const val KEY_MINE = "tb_mine"
        const val KEY_ALL = "tb_all"
        const val KEY_LABEL = "tb_label"
        const val KEY_SUB = "tb_sub"

        fun updateAll(c: Context) {
            val m = AppWidgetManager.getInstance(c)
            val ids = m.getAppWidgetIds(ComponentName(c, TasbeehWidgetProvider::class.java))
            if (ids.isEmpty()) return
            val p = KashefNative.prefs(c)
            val v = RemoteViews(c.packageName, R.layout.widget_tasbeeh)
            v.setTextViewText(R.id.wt_label, p.getString(KEY_LABEL, "") ?: "")
            v.setTextViewText(R.id.wt_all, String.format(Locale.US, "%,d", p.getLong(KEY_ALL, 0)))
            // السطر الصغير: نص جاهز من التطبيق (زي «من الأول 1,234»)، ولو مفيش يبقى الرقم لوحده
            val sub = p.getString(KEY_SUB, "") ?: ""
            v.setTextViewText(R.id.wt_mine, sub.ifEmpty { String.format(Locale.US, "%,d", p.getLong(KEY_MINE, 0)) })
            v.setOnClickPendingIntent(R.id.wt_root, PrayerAlarms.openApp(c))
            m.updateAppWidget(ids, v)
        }
    }
}
