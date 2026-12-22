# كاشف الدرر — قواعد المشروع

تطبيق أندرويد إسلامي (Flutter) بنفس طريقة بناء تطبيق «أذكاري». اقرا الملف ده قبل أي تعديل،
وبعده **`ROADMAP.md`**: فيه اللي اتعمل، واللي فاضل بالترتيب، وتعريف «خلصت» لأي ميزة، وخطوات كل جلسة.

## المميزات (بس دي)
القرآن الكريم (المصحف بصفحات مصحف المدينة والاستماع في كارت واحد، والآية بتتلوّن وهي بتتقري)، مواقيت الصلاة، أذكار الصباح، أذكار المساء،
حصن المسلم، الأربعون النووية، الحاسبة الشرعية (الزكاة والمواريث)، السبحة المليونية، إذاعة القرآن الكريم.
فضائل الأعمال والدين الإسلامي ومكتبة الكتب اتشالوا بقرار صاحب المشروع (11 ديسمبر 2026). القائمة في `lib/features.dart` وهي مصدر الرئيسية وأسماء عدّادات لوحة التحكم.

## التقنيات
- Flutter/Dart بنسخة stable **ثابتة** في `pubspec.yaml` (`environment.flutter`). الـ CI بيقراها من هناك
  (`flutter-version-file`). تغييرها قرار مقصود في commit لوحده.
- Material 3، والتصميم كله من `lib/theme.dart` (أخضر ودهبي، كروت بزوايا 28).
- اللي لازم يشتغل والتطبيق مقفول (منبّه الأذان، الويدجت، الإشعار الثابت) بـ Kotlin في
  `tool/android_kotlin/`، متوصّل بفلاتر عن طريق MethodChannel `kashef/native` (`lib/services/native.dart`).
- الحفظ بـ shared_preferences. التطبيق شغال كامل من غير نت؛ النت للزيادات بس.
- Firebase: FCM (موضوع `all`)، Firestore (`firestore.rules`)، App Check. من غير حساب إجباري ومن غير إعلانات.
  `lib/firebase_config.dart` فاضي = التطبيق شغال من غير لوحة تحكم.
- الصوت في الخلفية: just_audio + audio_service (`lib/services/audio.dart`)، مشغّل واحد للتطبيق كله.
- الملفات الكبيرة مش جوه التطبيق: بتتحمّل أول مرة من GitHub Pages (`docs/files/` على main) بـ
  `lib/services/file_store.dart`، وبيظهر `DownloadLine` («بيتحمّل…») أو `OfflineMessage`.

## أندرويد
- فولدر `android/` مش في المستودع. `tool/prepare_android.sh` بيعمله بـ `flutter create` ثم
  `tool/configure_android.py` بيضيف الصلاحيات والمستقبلات والويدجت والتوقيع وكود Kotlin.
- رقم الحزمة: `com.kashefaldurar.kashef_aldurar` (مايتغيرش بعد أول رفع على جوجل بلاي).
- التوقيع: Secrets `KASHEF_KEYSTORE_BASE64`, `KASHEF_KEYSTORE_PASSWORD`, `KASHEF_KEY_ALIAS`, `KASHEF_KEY_PASSWORD`.
  ممنوع أي ملف .jks/.keystore في المستودع.

## لوحة التحكم
- لوحة مستقلة على waledoweida.com/kashef-admin/ (مستودع waledoweida/waledoweida، TypeScript على Vercel).
- فيها: عدد مرات استخدام كل ميزة، الأعطال، إرسال إشعارات، رسالة التحديث (اختيارية دايمًا)، أرقام جوجل بلاي،
  عدّاد السبحة وهدفها، والإذاعات.
- من غير بيانات شخصية: عدّادات مجهولة بس (`lib/services/analytics.dart`, `crash_reporter.dart`).

## طريقة الشغل
- الشغل على فرع `dev`، والدمج في `main` بـ Pull Request. **ممنوع force-push على main أو dev.**
- GitHub Actions:
  1. `check.yml`: كل push — `tool/check_rules.sh` + `flutter analyze` + `flutter test`.
  2. `build.yml`: **يدوي بس**، أو `[build]` في رسالة الـcommit — APK + AAB. رقم البناء = أكبر رقم في الـ tags + 1.
     main = Release رسمي، dev = pre-release تجريبي.
  3. `device-test.yml`: main أو يدوي — المحاكي يمشي في كل الشاشات ويطلّع صور (Artifact `screenshots`).
- قبل كل نسخة: `python3 tool/new_release.py X.Y.Z` (رقم جديد + `release_notes/X.Y.Z.md` + `CHANGELOG.md`)
  واملا اللي اتغيّر ونص رسالة التحديث.
- الرفع على Google Play Console، والأعطال والتقييمات بتتابع من هناك.

## اللغة والكتابة
- الواجهة عربي بالعامية المصرية من اليمين للشمال، ومعاها إنجليزي كامل. كل النصوص في `lib/l10n/strings.dart`.
- التعليقات في الكود بالعربي وبتشرح «ليه» مش «إيه».
- **كل ميزة جديدة:** اختبار + ترجمة باللغتين + تسجيل استخدامها (`Analytics.feature/action`).

## ممنوع (والـ CI بيتأكد في `tool/check_rules.sh`)
- رسم صور بفلاتر في الخلفية (`toImage` / `renderFlutterWidget` / `takeScreenshot`): بيقفل التطبيق على موبايلات كتير.
  صور الشاشات في الاختبار بتتاخد بـ `adb screencap` من برّه.
- الاعتماد على نسخة فلاتر بتتغيّر لوحدها (`channel: stable` من غير رقم).
- تحديث إجباري، أو ميزة بتقف تمامًا لو مفيش نت (لازم رسالة واضحة والباقي شغال).

## البناء على اللاب توب (الأساس من 22 ديسمبر 2026، بطلب وليد)
- أي بناء بيتعمل على لاب توب وليد: `Build-Kashef.bat` في فولدر `Projects`، من آخر commit على `dev`. GitHub احتياطي بس وبعد إذنه.
- رقم البناء مشترك بين المكانين. بناء اللاب توب الناجح بيحط tag اسمه `local-N`، وماتمسحش الـ tags دي.
- أصوات الأذان على اللاب توب نسخة محفوظة من بناء 53 (من غير ffmpeg). لو `tool/fetch_sounds.py` اتغيّر، السكربت بيقف لحد ما تتجدد.
