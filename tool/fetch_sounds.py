"""بينزّل أصوات أذان مرخّصة ترخيص حر من Wikimedia Commons وقت البناء (build.yml).

ليه وقت البناء ومش جوه المستودع: الملفات كبيرة، وكمان بنتأكد من ترخيص كل ملف من Commons
نفسه في كل بناء. أي ملف ترخيصه مش حر (ملكية عامة أو CC0 أو CC BY / CC BY-SA) بيتساب،
واسم صاحب التسجيل ونوع الترخيص بيتكتبوا جوه التطبيق (شاشة صوت الأذان) عشان نلتزم بشروط النسبة.

نفس قايمة الأصوات وطريقة الفحص اللي في تطبيق «أذكاري» (tool/fetch_sounds.py هناك).

الناتج:
  android/app/src/main/res/raw/adhan_<key>.mp3 لكل صوت نجح
  android/app/src/main/res/raw/keep_adhan.xml  (عشان ضغط الموارد مايشيلهمش: بنوصلهم بالاسم مش بـ R.raw)
  lib/prayer/adhan_voices.g.dart              (قايمة الأصوات اللي نجحت + بيانات النسبة)
لو Commons وقع أو كل الأصوات فشلت، البناء بيكمّل والتطبيق بيستخدم صوت الإشعارات العادي.
"""
import json
import os
import re
import subprocess
import sys
import urllib.parse
import urllib.request

# (المفتاح، ملف Commons). الأسماء والوصف بالعربي والإنجليزي في lib/l10n/strings.dart (voice_<key>).
# الترتيب هنا هو ترتيب الشاشة، وأول صوت ينجح هو الافتراضي.
VOICES = [
    ("makkah", "File:Adhan, Great Mosque of Mecca - Jan 21, 2013.webm"),
    ("madinah", "File:33937 ejaz215 call-to-prayer-from-the-prophet-s-mo.ogg"),
    ("calm", "File:Beautiful adhan.ogg"),
    ("aaqib", "File:The Adhan - Muslim Call to Prayer - Aaqib Azeez.mp3"),
    ("classic", "File:Azan.ogg"),
    ("sabah", "File:Call to prayer by Sabah Fakhry.mp3"),
]
UA = "KashefAldurarBuild/1.0 (Android app build script)"
OK_LICENSE = re.compile(r"^(cc0|public domain|pd\b|cc[- ]by(-sa)?[- ]\d)", re.I)
MAX_SECONDS = 240  # أندرويد بيشغّل صوت الإشعار كله، فبنقصّ أي تسجيل أطول من 4 دقايق
MIN_BYTES = 50_000

RAW = "android/app/src/main/res/raw"
GEN = "lib/prayer/adhan_voices.g.dart"


def api(title):
    q = urllib.parse.urlencode({
        "action": "query", "titles": title, "prop": "imageinfo", "format": "json",
        "iiprop": "url|size|extmetadata|mediatype",
        "iiextmetadatafilter": "LicenseShortName|Artist|Credit",
    })
    req = urllib.request.Request("https://commons.wikimedia.org/w/api.php?" + q, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=30) as r:
        d = json.load(r)
    page = next(iter(d["query"]["pages"].values()))
    info = page.get("imageinfo", [{}])[0]
    meta = info.get("extmetadata", {})

    def clean(k):
        return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", meta.get(k, {}).get("value", ""))).strip()

    return info.get("url"), clean("LicenseShortName"), clean("Artist")


def note(msg):
    print(f"::notice title=Adhan sound::{msg}")


def warn(msg):
    print(f"::warning title=Adhan sound::{msg}")


def dart(s):
    # النص ده جاي من Commons: بنشيل أي حاجة ممكن تكسر نص Dart
    return re.sub(r"[\\$\n\r]", "", s).replace("'", "’")


def seconds(path):
    res = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                         capture_output=True, text=True)
    try:
        return int(float(res.stdout.strip()))
    except ValueError:
        return 0


def fetch(key, title):
    url, lic, artist = api(title)
    if not url or not OK_LICENSE.search(lic or ""):
        raise RuntimeError(f"license not free ({lic})")
    url = url.split("?")[0]
    src = f"/tmp/adhan_src_{key}{os.path.splitext(url)[1]}"
    out = os.path.join(RAW, f"adhan_{key}.mp3")
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=180) as r, open(src, "wb") as f:
        f.write(r.read())
    # صوت واحد (mono) و64k: الأذان كلام وصوت بشري، والحجم بيفرق في حجم التطبيق.
    # loudnorm بيخلّي كل الأصوات بنفس العلو تقريبًا، والـ fade بيقفل التسجيل اللي اتقص بهدوء.
    res = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-vn", "-ac", "1", "-ar", "44100",
                          "-t", str(MAX_SECONDS),
                          "-af", f"loudnorm=I=-14:TP=-1.5,afade=t=out:st={MAX_SECONDS - 3}:d=3",
                          "-b:a", "64k", out], capture_output=True, text=True)
    if res.returncode != 0:
        raise RuntimeError("ffmpeg: " + res.stderr[-300:])
    size = os.path.getsize(out)
    if size < MIN_BYTES:
        os.remove(out)
        raise RuntimeError(f"too small ({size} bytes)")
    credit = f"{title.replace('File:', '')} — {(artist or 'Wikimedia Commons')[:100]} — {lic}"
    return credit, seconds(out), size


def main():
    os.makedirs(RAW, exist_ok=True)
    got = []
    for key, title in VOICES:
        try:
            credit, secs, size = fetch(key, title)
        except Exception as e:  # noqa: BLE001 — أي فشل في صوت مايوقّفش الباقي
            warn(f"{key} ({title}): {e}")
            continue
        got.append((key, credit, secs))
        note(f"{key}: {credit} ({secs}s, {size // 1024} KB)")

    with open(os.path.join(RAW, "keep_adhan.xml"), "w", encoding="utf-8") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n')
        f.write('<resources xmlns:tools="http://schemas.android.com/tools" tools:keep="@raw/adhan_*" />\n')

    with open(GEN, "w", encoding="utf-8") as f:
        f.write("// اتولّد بـ tool/fetch_sounds.py وقت البناء. ماتعدّلوش بإيدك.\n")
        f.write("// النسخة اللي في المستودع فاضية: الأصوات بتتضاف في build.yml بس.\n")
        f.write("import 'adhan_voice.dart';\n\n")
        f.write("const kAdhanVoices = <AdhanVoice>[\n")
        for key, credit, secs in got:
            f.write(f"  AdhanVoice('{key}', '{dart(credit)}', {secs}),\n")
        f.write("];\n")
    note(f"{len(got)} of {len(VOICES)} adhan voices ready")


if __name__ == "__main__":
    sys.exit(main())
