# كاشف الدرر في Play Console: الإجابات المقترحة

الإجابات دي مبنية على كود التطبيق (ديسمبر 2026). الإقرارات نفسها قرار صاحب الحساب، فراجعها قبل ما تبعتها.
لو اتضاف للتطبيق حاجة بتبعت بيانات (حساب، إعلانات، Firebase Analytics…)، لازم الإجابات دي تتعدّل.

## بيانات التطبيق

- اسم الحزمة: `com.kashefaldurar.kashef_aldurar` (مايتغيرش بعد أول رفع).
- الملف اللي بيترفع: الـ `.aab` من Releases (متوقّع بمفتاح الرفع، شهادة `CN=Kashef Al-Durar`، SHA-256 يبدأ بـ `BD:95:BC:5A`).
- Play App Signing: سيبه شغّال (الافتراضي). جوجل بتحتفظ بمفتاح التوقيع النهائي، ومفتاحنا هو مفتاح الرفع بس.
  بعد أول رفع: انسخ SHA-1 وSHA-256 بتوع «App signing key» من Play Console ← Test and release ← App integrity،
  وضيفهم لتطبيق أندرويد في Firebase (عشان App Check وPlay Integrity يشتغلوا على النسخة اللي من المتجر).
- الفئة: Books & Reference (أو Lifestyle). البريد الإلكتروني للتواصل: إيميل المطوّر بتاعك.
- سياسة الخصوصية: https://waledoweida.com/apps/kashef/privacy/

## App access
كل المميزات متاحة من غير تسجيل دخول ← «All functionality in my app is available without any access restrictions».

## Ads
التطبيق مافيهوش إعلانات ← No.

## Content rating (استبيان IARC)
- الفئة: Reference, News, or Educational.
- عنف، جنس، ألفاظ، مخدرات، قمار، رعب: كله No.
- المستخدمين بيكلموا بعض أو بيتبادلوا محتوى: No.
- بيشارك مكان المستخدم مع مستخدمين تانيين: No.
- شراء رقمي: No.
- النتيجة المتوقعة: للجميع (Everyone / PEGI 3 / 3+).

## Target audience
- المقترح: 13 سنة وأكبر (13-15، 16-17، 18+).
- السبب: لو اخترت أقل من 13، التطبيق بيدخل تحت سياسة Families، ودي ليها شروط زيادة على المكتبات اللي بتبعت بيانات
  (رقم التثبيت العشوائي وFirebase). التطبيق نفسه مناسب لكل الأعمار، والتقييم «للجميع» مش متأثر بالاختيار ده.
- «هل التطبيق ممكن يجذب الأطفال عن غير قصد؟»: No.

## News app / Health / Financial features / Government / COVID
- News: No. Health apps: My app does not have any health features.
- Financial features: «My app doesn't provide any financial features» (حاسبة الزكاة حساب بس، مفيهاش فلوس بتتحرك).
- Government app: No.

## Advertising ID
التطبيق مابيستخدمش معرّف الإعلانات (مفيش صلاحية AD_ID في النسخة) ← No.

## Foreground service (Media playback)
التطبيق بيستخدم foregroundServiceType=mediaPlayback في حاجتين:
1. تشغيل تلاوة القرآن وإذاعة القرآن والشاشة مقفولة أو التطبيق في الخلفية (audio_service).
2. تشغيل الأذان كامل في وقت الصلاة (AdhanService)، مع زرار «إيقاف الأذان» في الإشعار.
الوصف المقترح (إنجليزي): «The app plays Quran recitations, Quran radio and the full adhan at prayer time while the app is in the background or the screen is off. The user starts or stops playback from the app or the media notification.»
Play Console بيطلب لينك فيديو قصير بيوضّح ده (مثلًا فيديو على يوتيوب «غير مدرج»): شغّل سورة، اقفل الشاشة، والصوت مكمّل وفيه إشعار تحكم.

## Exact alarms
التطبيق بيستخدم SCHEDULE_EXACT_ALARM (مش USE_EXACT_ALARM)، فمفيش إقرار مطلوب. لو المستخدم مارضيش يسمح، الأذان بيرجع لمنبّه عادي.

## Data safety (أمان البيانات)
- هل التطبيق بيجمع أو بيشارك بيانات من الأنواع المطلوبة؟ Yes.
- كل البيانات مشفّرة وهي بتتنقل؟ Yes (Firebase بيستخدم HTTPS).
- المستخدم يقدر يعمل حساب؟ No accounts. طلب مسح البيانات: مالوش رابط، لأن مفيش بيانات مربوطة بشخص.

| نوع البيانات | بيتجمع؟ | بيتشارك؟ | مؤقت؟ | اختياري؟ | الغرض |
|---|---|---|---|---|---|
| App activity ← App interactions | Yes | No | No | Required | Analytics |
| App info and performance ← Diagnostics | Yes | No | No | Required | Analytics |
| Device or other IDs | Yes | No | No | Required | App functionality, Analytics |
| Location ← Approximate location | Yes (اختيار حذر، شوف تحت) | No | Yes | Optional | App functionality |

ليه:
- **App interactions + Diagnostics:** مرة في اليوم بيتبعت لـ Firestore عدد مرات فتح كل ميزة، ونوع العطل ومكانه في الكود (`lib/services/analytics.dart`, `crash_reporter.dart`).
- **Device or other IDs:** رقم تثبيت عشوائي مع الملخص اليومي، ورقم Firebase Cloud Messaging عشان الإشعارات العامة توصل.
- **Approximate location:** المكان التقريبي بيتحفظ على الموبايل بس ومابيوصلش لينا، لكن اسم المدينة بيتجاب من خدمة Geocoder بتاعة أندرويد،
  ودي ممكن تكلّم سيرفرات جوجل. الأسلم نقول إنه بيتجمع «مؤقتًا» لوظيفة التطبيق. لو عايز تقول No، شيل اسم المدينة من Geocoder الأول.
- **مش بيتجمع:** الاسم، الإيميل، الرقم، جهات الاتصال، الصور، الملفات (صوت الأذان اللي بيختاره المستخدم بيفضل على الموبايل)، المشتريات، والمكان الدقيق.
- Firebase مش «مشاركة» لأنه مقدّم خدمة شغّال لحسابنا.

## Closed testing (12 مختبر × 14 يوم)
حسابات المطوّر الشخصية اللي اتعملت بعد 13 نوفمبر 2023 لازم تعمل اختبار مغلق للتطبيق فيه 12 مختبر على الأقل،
مشتركين 14 يوم ورا بعض، قبل ما تقدّم على الإصدار للعامة (Production). لو حسابك أقدم من كده أو شركة، الخطوة دي مش مطلوبة،
والـ Dashboard في Play Console هو اللي بيقول.
المصدر: https://support.google.com/googleplay/android-developer/answer/14151465
