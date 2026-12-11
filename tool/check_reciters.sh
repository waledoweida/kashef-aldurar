#!/bin/bash
# بيتأكد إن روابط التلاوات (EveryAyah.com) شغالة لكل قارئ في lib/quran/reciters.dart:
# أول آية، وآية الكرسي، وآخر آية في المصحف. التشغيل: bash tool/check_reciters.sh
cd "$(dirname "$0")/.." || exit 1
folders=$(grep -oE "'[^' ]+'\)," lib/quran/reciters.dart | cut -d"'" -f2 | sort -u)
fail=0
for f in $folders; do
  for a in 001001 002255 114006; do
    read -r code size < <(curl -s -o /dev/null -w "%{http_code} %{size_download}" -L --max-time 30 "https://everyayah.com/data/$f/$a.mp3")
    if [ "$code" != "200" ] || [ "${size%.*}" -lt 1024 ]; then
      echo "FAIL $f $a ($code, $size bytes)"
      fail=1
    else
      echo "ok   $f $a"
    fi
  done
done
[ "$(echo "$folders" | wc -l)" -eq 12 ] || { echo "FAIL: المفروض 12 قارئ"; fail=1; }
exit $fail
