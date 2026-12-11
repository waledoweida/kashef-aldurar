#!/bin/bash
# بيتشغّل جوه المحاكي (device-test.yml): الجولة الآلية + صورة لكل شاشة + فحص الأعطال.
# الصور بتتاخد بـ adb screencap من برّه التطبيق، مش من جوه فلاتر (toImage ممنوع في المشروع).
OUT=device_out
mkdir -p $OUT
PKG=com.kashefaldurar.kashef_aldurar
note() { echo "::notice title=device::$*"; }
err() { echo "::error title=device::$*"; }

adb logcat -c
# الإشعارات والمكان بيتدّوا أول ما التطبيق يتثبّت، عشان رسايل الأذونات ماتغطيش الصور
( for i in $(seq 1 300); do
    if adb shell pm list packages | grep -q "$PKG"; then
      adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS || true
      adb shell pm grant $PKG android.permission.ACCESS_COARSE_LOCATION || true
      break
    fi
    sleep 2
  done ) &

flutter test integration_test/app_test.dart -d emulator-5554 --reporter expanded > $OUT/itest.log 2>&1 &
TEST=$!

# بنراقب السجل: كل SHOT:<اسم> جديد ناخد له صورة
taken=""
while kill -0 $TEST 2>/dev/null; do
  for s in $(grep -oE 'SHOT:[A-Za-z0-9_]+' $OUT/itest.log 2>/dev/null | cut -d: -f2); do
    case " $taken " in *" $s "*) ;; *)
      sleep 1
      adb exec-out screencap -p > "$OUT/$s.png"
      taken="$taken $s"
      note "screenshot $s"
    ;; esac
  done
  sleep 1
done
wait $TEST
IT=$?
adb logcat -d > $OUT/logcat.txt

if [ $IT -eq 0 ]; then note "integration test PASSED ($(echo $taken | wc -w) screenshots)"; else
  err "integration test FAILED"
  msg=$(grep -v '^\s*$' $OUT/itest.log | tail -n 80 | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}')
  echo "::error title=itest log::$msg"
fi

PAT="FATAL EXCEPTION|E/flutter|E/AndroidRuntime|Unhandled Exception"
n=$(grep -cE "$PAT" $OUT/logcat.txt)
if [ "$n" -gt 0 ]; then
  msg=$(grep -E -A4 "$PAT" $OUT/logcat.txt | head -n 60 | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}')
  echo "::error title=crashes ($n)::$msg"
  IT=1
else
  note "no crashes in logcat"
fi
exit $IT
