package com.kashefaldurar.kashef_aldurar

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.app.PendingIntent
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/**
 * تشغيل الأذان كامل في وقته.
 *
 * قبل كده الأذان كان «صوت إشعار»: بيتبع صوت الإشعارات (اللي كتير بيبقى واطي أو مقفول)،
 * وبعض الموبايلات بتقطعه أو مابتشغّلوش خالص. دلوقتي بيشتغل في خدمة أمامية بـ MediaPlayer على
 * صوت المنبّه، فبيكمّل للآخر حتى والشاشة مقفولة، ومعاه زرار «إيقاف الأذان».
 *
 * لو الموبايل صامت أو على الهزاز والمستخدم مافعّلش «الأذان والهاتف صامت»: إشعار عادي بس (بيهز
 * لو الموبايل على الهزاز)، عشان مايرنّش في المسجد أو في اجتماع.
 */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private var title = ""
    private var body = ""
    private val handler = Handler(Looper.getMainLooper())

    // أمان: أطول أذان عندنا أقل من 5 دقايق، فبعد 7 دقايق الخدمة بتقفل نفسها مهما حصل
    private val safety = Runnable { finish(showAfter = true) }

    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        // مكالمة جت أو تطبيق تاني أخد الصوت: الأذان يقف
        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
            finish(showAfter = true)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == KashefNative.ACTION_STOP_ADHAN) {
            finish(showAfter = false)
            return START_NOT_STICKY
        }
        // أذان جديد وصل والقديم لسه شغال (تجربة مثلًا): نوقف القديم من غير ما نقفل الخدمة
        release()
        title = intent?.getStringExtra(EXTRA_TITLE) ?: ""
        body = intent?.getStringExtra(EXTRA_BODY) ?: ""
        val raw = intent?.getStringExtra(EXTRA_RAW) ?: ""
        try {
            val type = if (Build.VERSION.SDK_INT >= 29) ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK else 0
            ServiceCompat.startForeground(this, PrayerAlarms.ADHAN_ID, playingNotification(), type)
        } catch (_: Exception) {
            // النظام رفض الخدمة الأمامية: الطريقة القديمة (صوت الإشعار) أحسن من مفيش أذان
            KashefNative.showAdhan(this, PrayerAlarms.ADHAN_ID, title, body)
            stopSelf()
            return START_NOT_STICKY
        }
        if (!play(raw)) {
            ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
            KashefNative.showAdhan(this, PrayerAlarms.ADHAN_ID, title, body)
            stopSelf()
            return START_NOT_STICKY
        }
        handler.removeCallbacks(safety)
        handler.postDelayed(safety, 7 * 60_000L)
        return START_NOT_STICKY
    }

    private fun play(raw: String): Boolean {
        val id = KashefNative.rawId(this, raw)
        if (id == 0) return false
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val mp = try {
            MediaPlayer.create(this, id, attrs, 0)
        } catch (_: Exception) {
            null
        } ?: return false
        mp.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
        mp.setOnCompletionListener { finish(showAfter = true) }
        mp.setOnErrorListener { _, _, _ ->
            finish(showAfter = true)
            true
        }
        player = mp
        requestFocus(attrs)
        mp.start()
        return true
    }

    private fun requestFocus(attrs: AudioAttributes) {
        val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        if (Build.VERSION.SDK_INT >= 26) {
            val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attrs)
                .setOnAudioFocusChangeListener(focusListener, handler)
                .build()
            focus = req
            am.requestAudioFocus(req)
        } else {
            @Suppress("DEPRECATION")
            am.requestAudioFocus(focusListener, AudioManager.STREAM_ALARM, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        }
    }

    private fun release() {
        handler.removeCallbacks(safety)
        player?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        player = null
        val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        if (Build.VERSION.SDK_INT >= 26) {
            focus?.let { am.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            am.abandonAudioFocus(focusListener)
        }
        focus = null
    }

    /** بعد ما الأذان يخلص بيفضل إشعار هادي «حان الآن موعد أذان ...». لو المستخدم وقّفه بإيده مابيرجعش. */
    private fun finish(showAfter: Boolean) {
        release()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        if (showAfter && title.isNotEmpty()) {
            val n = NotificationCompat.Builder(this, KashefNative.CH_ADHAN_PLAY)
                .setSmallIcon(R.drawable.ic_stat_kashef)
                .setContentTitle(title)
                .setContentText(body)
                .setSilent(true)
                .setAutoCancel(true)
                .setContentIntent(PrayerAlarms.openApp(this))
                .build()
            try {
                NotificationManagerCompat.from(this).notify(PrayerAlarms.ADHAN_ID, n)
            } catch (_: SecurityException) {
            }
        }
        stopSelf()
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }

    private fun playingNotification() = NotificationCompat.Builder(this, KashefNative.CH_ADHAN_PLAY)
        .setSmallIcon(R.drawable.ic_stat_kashef)
        .setContentTitle(title)
        .setContentText(body)
        .setCategory(NotificationCompat.CATEGORY_ALARM)
        .setPriority(NotificationCompat.PRIORITY_HIGH)
        .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
        .setOngoing(true)
        .setContentIntent(PrayerAlarms.openApp(this))
        // سحب الإشعار أو زرار الإيقاف بيوقّفوا الأذان
        .setDeleteIntent(stopIntent(this))
        .addAction(0, KashefNative.stopLabel(this), stopIntent(this))
        .build()

    companion object {
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_RAW = "raw"

        fun stopIntent(c: Context): PendingIntent =
            PendingIntent.getService(c, 3, Intent(c, AdhanService::class.java).setAction(KashefNative.ACTION_STOP_ADHAN),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

        /**
         * الأذان في وقته. بيتنادى من المنبّه (وقت الصلاة أو التجربة).
         * الخدمة الأمامية مسموح تبدأ من الخلفية لأن منبّه دقيق هو اللي صحّاها؛ لو النظام رفض
         * (المنبّه مش دقيق مثلًا) بنرجع لإشعار بصوت الأذان.
         */
        fun start(c: Context, title: String, body: String) {
            val p = KashefNative.prefs(c)
            val raw = p.getString(KashefNative.KEY_VOICE, "system") ?: "system"
            val am = c.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            val loud = am == null || am.ringerMode == AudioManager.RINGER_MODE_NORMAL
            val inSilent = p.getBoolean(KashefNative.KEY_SILENT, false)
            if (KashefNative.rawId(c, raw) == 0 || (!loud && !inSilent)) {
                KashefNative.showAdhan(c, PrayerAlarms.ADHAN_ID, title, body)
                return
            }
            val i = Intent(c, AdhanService::class.java)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_BODY, body)
                .putExtra(EXTRA_RAW, raw)
            try {
                ContextCompat.startForegroundService(c, i)
            } catch (_: Exception) {
                KashefNative.showAdhan(c, PrayerAlarms.ADHAN_ID, title, body)
            }
        }
    }
}
