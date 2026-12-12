# مصادر البيانات

كل ملف بيانات في التطبيق ومصدره اللي اتنقل منه. أي ملف جديد يتضاف هنا قبل الدمج.

| الملف | المحتوى | المصدر |
|---|---|---|
| `surahs.json` | أسماء السور الـ 114 (عربي وإنجليزي)، وعدد آياتها، ومكية ولا مدنية | [Tanzil.net](https://tanzil.net) — `quran-data.xml` (CC-BY)، متولّد بـ `tool/gen_surahs.py` من `third_party/tanzil/quran-data.xml` |
| `quran-uthmani.txt` | نص المصحف بالرسم العثماني، آية في كل سطر بالترتيب (6236 آية) | [Tanzil.net](https://tanzil.net) — Tanzil Quran Text (Uthmani, Version 1.1)، رخصة CC-BY 3.0. الملف متنقول **زي ما هو بالبايت** من مستودع صاحب المشروع `waledoweida/Athkari` (`assets/quran/uthmani.txt`، اللي اتجاب من tanzil.net بـ `fetch-quran.yml`). شروط تنزيل: ممنوع تعديل النص، ولازم يفضل التنبيه اللي في أول الملف، ويتكتب المصدر ورابطه في التطبيق |
| `pages.json` | بداية كل صفحة من صفحات مصحف المدينة (604 صفحة) وبداية كل جزء (30 جزء)، بالسورة والآية | [Tanzil.net](https://tanzil.net) — `quran-data.xml` (CC-BY)، الجزء `<pages>` و`<juzs>`، متولّد بـ `tool/gen_pages.py` من `third_party/tanzil/quran-data.xml` (نفس الملف اللي في Athkari بالبايت) |
| `../fonts/AmiriQuran-Regular.ttf` | خط المصحف | [Amiri Quran](https://github.com/aliftype/amiri) من Google Fonts، رخصة SIL OFL 1.1 (`assets/fonts/OFL.txt`). متنقول من نفس مستودع Athkari |
| التلاوات (مش جوه التطبيق) | ملف mp3 لكل آية، 12 قارئ | [EveryAyah.com](https://everyayah.com) — `https://everyayah.com/data/<فولدر القارئ>/<SSSAAA>.mp3` |
| أصوات الأذان (مش في المستودع) | 6 تسجيلات أذان في `res/raw/adhan_<key>.mp3`: الحرم المكي، المسجد النبوي، أذان هادئ، عاقب عزيز، أذان تقليدي، صباح فخري | [Wikimedia Commons](https://commons.wikimedia.org). `tool/fetch_sounds.py` بينزّلها وقت البناء في `build.yml`، وبيقبل بس الملكية العامة وCC0 وCC BY وCC BY-SA حسب الترخيص المكتوب في Commons وقتها. اسم الملف وصاحبه والترخيص بيظهروا في شاشة «صوت الأذان» (شرط النسبة). نفس القايمة اللي في تطبيق «أذكاري» |
| `adhkar.json` | أذكار الصباح والمساء | **لسه فاضي.** مستني نسخة نصية (Word أو نص) من «حصن المسلم» لسعيد بن علي بن وهف القحطاني، من ناشر موثوق |
| `hisn.json` | حصن المسلم (132 بابًا، 265 ذكرًا) | نسخة Word المنشورة على [إسلام هاوس](https://islamhouse.com/ar/books/2522) — `ar_Hisn_Almuslim.docx` (SHA-256 `7509ed8d485bd6f6af1b2edb12f4066f4d12d1959bcafc04697cd319c6ff3e8a`)، النص الخام المنقول في `third_party/hisn-al-muslim/islamhouse-word.md`، والملف مولّد بـ `tool/gen_content.py`. تخريج كل ذكر من حواشي نفس النسخة. اتراجعت على النسخة المطبوعة من الكتاب، وفيها 3 تصحيحات: عنوان الباب 110 «الدعاء عند سماع صياح الديك ونهيق الحمار» كان مكتوب في الوورد كأنه ذكر جوه الباب 109 فبقى باب لوحده، وكسرة «بِالدُّعَاءِ» في عنوان الباب 72، و«ومسلم، 4/ 2075» في تخريج «أستغفر الله وأتوب إليه» (رقم الجزء كان ناقص) |
| `nawawi.json` | الأربعون النووية (42 حديثًا) | [sunnah.com/nawawi40](https://sunnah.com/nawawi40) — النص العربي المشكّل، اتنقل بالحرف إلى `third_party/nawawi40/sunnah.com-nawawi40.md` وبعده `tool/gen_content.py`. التخريج جوه نص الحديث زي ما هو في المصدر |

## إزاي يتملا ملف فاضي
1. اكتب النص في ملف Markdown بالشكل اللي في `tool/gen_content.py`، منقول **بالحرف والتشكيل** من المصدر.
2. `python3 tool/gen_content.py <الملف.md> assets/data/<id>.json --source "<اسم المصدر>"`
3. حدّث السطر هنا باسم المصدر ورابطه، واطلب مراجعة صاحب المشروع قبل الدمج في main.
