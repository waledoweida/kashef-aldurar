# مصادر البيانات

كل ملف بيانات في التطبيق ومصدره اللي اتنقل منه. أي ملف جديد يتضاف هنا قبل الدمج.

| الملف | المحتوى | المصدر |
|---|---|---|
| `surahs.json` | أسماء السور الـ 114 (عربي وإنجليزي)، وعدد آياتها، ومكية ولا مدنية | [Tanzil.net](https://tanzil.net) — `quran-data.xml` (CC-BY)، متولّد بـ `tool/gen_surahs.py` من `third_party/tanzil/quran-data.xml` |
| التلاوات (مش جوه التطبيق) | ملف mp3 لكل آية، 12 قارئ | [EveryAyah.com](https://everyayah.com) — `https://everyayah.com/data/<فولدر القارئ>/<SSSAAA>.mp3` |
