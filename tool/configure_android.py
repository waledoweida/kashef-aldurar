"""يجهّز ملفات أندرويد اللي `flutter create` بيعملها: الاسم، الصلاحيات، المستقبلات، الويدجت،
كود Kotlin، وإعدادات Gradle والتوقيع.

فولدر android/ مش متخزّن في المستودع: بيتعمل من جديد في كل بناء ثم السكربت ده يعدّله،
عشان ترقية نسخة فلاتر تجيب ملفات أندرويد الجديدة بتاعتها من غير ما نصلّح ملفات قديمة بإيدينا.

التوقيع: لو متغيرات KASHEF_KEYSTORE* موجودة (من GitHub Secrets) النسخة بتتوقّع بمفتاح الرفع
بتاع جوجل بلاي. لو مش موجودة بتتوقّع بمفتاح debug (تنفع للتجربة على الموبايل بس، مش للرفع).
"""
import os
import pathlib
import re
import shutil
import sys

root = pathlib.Path(".")
manifest = root / "android/app/src/main/AndroidManifest.xml"
m = manifest.read_text(encoding="utf-8")

m = re.sub(r'android:label="[^"]*"', 'android:label="كاشف الدرر"', m, count=1)

perms = [
    "android.permission.INTERNET",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.VIBRATE",
    "android.permission.ACCESS_COARSE_LOCATION",
    # منبّه الأذان في وقته بالظبط؛ لو المستخدم مارضيش، الكود بيرجع للمنبّه العادي
    "android.permission.SCHEDULE_EXACT_ALARM",
    # الصوت في الخلفية (audio_service)
    "android.permission.WAKE_LOCK",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
]
block = "".join(f'    <uses-permission android:name="{p}"/>\n' for p in perms if p not in m)
m = m.replace("<application", block + "    <application", 1)

# الإذاعة: http مسموح لسيرفرات البث بس (tool/android_res/xml/network_security_config.xml)
if "networkSecurityConfig" not in m:
    m = m.replace("<application", '<application android:networkSecurityConfig="@xml/network_security_config"', 1)

# فتح رابط جوجل بلاي من رسالة التحديث (أندرويد 11+ محتاج يعرف إن التطبيق بيفتح روابط)
if "android.intent.action.VIEW" not in m.split("<application")[0]:
    m = m.replace("<application", """<queries>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>
    </queries>
    <application""", 1)

parts = {
    "com.ryanheise.audioservice.AudioService": """
        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback" android:exported="true">
            <intent-filter><action android:name="android.media.browse.MediaBrowserService" /></intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">
            <intent-filter><action android:name="android.intent.action.MEDIA_BUTTON" /></intent-filter>
        </receiver>
""",
    # المنبّه والإشعار الثابت لازم يرجعوا بعد إعادة تشغيل الموبايل أو تغيير الساعة/المنطقة
    ".PrayerReceiver": """
        <receiver android:name=".PrayerReceiver" android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.TIME_SET"/>
                <action android:name="android.intent.action.TIMEZONE_CHANGED"/>
                <action android:name="com.kashefaldurar.kashef_aldurar.PRAYER_FIRE"/>
                <action android:name="com.kashefaldurar.kashef_aldurar.TEST_ADHAN"/>
                <!-- المستخدم سمح بالمنبهات الدقيقة: نعيد جدولة الأذان دقيق -->
                <action android:name="android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED"/>
            </intent-filter>
        </receiver>
""",
    # الأذان كامل بصوت المنبّه (tool/android_kotlin/AdhanService.kt)
    ".AdhanService": """
        <service android:name=".AdhanService" android:exported="false"
            android:foregroundServiceType="mediaPlayback" />
""",
}


def widget(name, info, label):
    return f"""
        <receiver android:name=".{name}" android:exported="true" android:label="{label}">
            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/{info}" />
        </receiver>
"""


parts[".PrayerWidgetProvider"] = widget("PrayerWidgetProvider", "widget_prayer_info", "مواقيت الصلاة")
parts[".TasbeehWidgetProvider"] = widget("TasbeehWidgetProvider", "widget_tasbeeh_info", "السبحة")
for marker, xml in parts.items():
    if marker not in m:
        m = m.replace("</application>", xml + "    </application>", 1)
manifest.write_text(m, encoding="utf-8")

# Gradle
kts = root / "android/app/build.gradle.kts"
if not kts.exists():
    sys.exit("android/app/build.gradle.kts not found (flutter create changed?)")
g = kts.read_text(encoding="utf-8")
g = re.sub(r"minSdk\s*=\s*[\w.]+", "minSdk = 24", g, count=1)
# جوجل بلاي بيطلب استهداف أحدث API؛ maxOf عشان لو فلاتر نفسه رفعه مانرجّعوش
g = re.sub(r"targetSdk\s*=\s*flutter\.targetSdkVersion", "targetSdk = maxOf(flutter.targetSdkVersion, 36)", g, count=1)
g = re.sub(r"compileSdk\s*=\s*flutter\.compileSdkVersion", "compileSdk = maxOf(flutter.compileSdkVersion, 36)", g, count=1)
if "isCoreLibraryDesugaringEnabled" not in g:
    g = re.sub(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", g, count=1)

if os.environ.get("KASHEF_KEYSTORE_PATH"):
    signing = (
        "android {\n"
        "    signingConfigs {\n"
        '        create("upload") {\n'
        '            storeFile = file(System.getenv("KASHEF_KEYSTORE_PATH"))\n'
        '            storePassword = System.getenv("KASHEF_KEYSTORE_PASSWORD")\n'
        '            keyAlias = System.getenv("KASHEF_KEY_ALIAS")\n'
        '            keyPassword = System.getenv("KASHEF_KEY_PASSWORD")\n'
        "        }\n"
        "    }\n"
    )
    g = re.sub(r"android\s*\{\n", lambda _: signing, g, count=1)
    g = g.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("upload")')
    assert 'getByName("upload")' in g, "release signing not configured"
    print("signing: upload key")
else:
    print("signing: debug key (no KASHEF_KEYSTORE_PATH) — not for Google Play")

g += (
    "\n\ndependencies {\n"
    '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n'
    # NotificationCompat للإشعارات والويدجت في كود Kotlin بتاعنا
    '    implementation("androidx.core:core-ktx:1.13.1")\n'
    "}\n"
)
kts.write_text(g, encoding="utf-8")

# R8: بيشيل دوال البلجنز اللي بتتنادى من Dart لأنه مايشوفهاش، فالتطبيق يقع في الـ release
rules = root / "android/app/proguard-rules.pro"
rules.write_text(
    "-keep class io.flutter.plugins.** { *; }\n"
    "-keep class com.ryanheise.** { *; }\n"
    "-keep class com.baseflow.** { *; }\n"
    "-keep class com.kashefaldurar.** { *; }\n",
    encoding="utf-8",
)

props = root / "android/gradle.properties"
if props.exists():
    gp = props.read_text(encoding="utf-8")
    gp = re.sub(r"^org\.gradle\.jvmargs=.*$", "org.gradle.jvmargs=-Xmx4g -XX:MaxMetaspaceSize=1g", gp, flags=re.M)
    props.write_text(gp, encoding="utf-8")

# الموارد (أيقونة الإشعار، الويدجت)
src = root / "tool/android_res"
for folder in src.iterdir():
    if folder.is_dir():
        dest = root / "android/app/src/main/res" / folder.name
        dest.mkdir(parents=True, exist_ok=True)
        for f in folder.iterdir():
            shutil.copy(f, dest / f.name)

# كود Kotlin جنب MainActivity، بنفس الـ package بتاعها
mains = list((root / "android/app/src/main/kotlin").rglob("MainActivity.kt"))
if not mains:
    sys.exit("MainActivity.kt not found")
main_kt = mains[0]
pkg = re.search(r"^package\s+([\w.]+)", main_kt.read_text(encoding="utf-8"), re.M).group(1)
for f in (root / "tool/android_kotlin").glob("*.kt"):
    code = re.sub(r"^package\s+[\w.]+", f"package {pkg}", f.read_text(encoding="utf-8"), count=1, flags=re.M)
    (main_kt.parent / f.name).write_text(code, encoding="utf-8")

# MainActivity لازم تبقى AudioServiceActivity عشان الصوت يكمّل والشاشة مقفولة
main_kt.write_text(
    f"""package {pkg}

import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {{
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {{
        super.configureFlutterEngine(flutterEngine)
        KashefNative.register(this, flutterEngine)
    }}

    // اختيار ملف صوت الأذان من الموبايل
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {{
        if (!KashefNative.onActivityResult(this, requestCode, resultCode, data)) {{
            super.onActivityResult(requestCode, resultCode, data)
        }}
    }}
}}
""",
    encoding="utf-8",
)
print("Android configured:", pkg)
