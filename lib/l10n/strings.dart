/// كل نصوص الواجهة في ملف واحد بالعربي (عامية مصرية) والإنجليزي.
/// اتعملت كده بدل ملفات arb عشان أي ميزة جديدة تضيف نصوصها في مكان واحد،
/// واختبار test/strings_test.dart بيتأكد إن مفيش مفتاح ناقص في أي لغة.
class S {
  /// اللغة الحالية؛ بتتغيّر من AppSettings بس عشان الواجهة كلها تتبني تاني معاها.
  static String lang = 'ar';

  static bool get isAr => lang == 'ar';

  static String t(String key) {
    final entry = all[key];
    if (entry == null) return key; // أحسن من إن التطبيق يقع لو مفتاح اتنسى
    return entry[lang] ?? entry['ar'] ?? key;
  }

  static const Map<String, Map<String, String>> all = {
    'app_name': {'ar': 'كاشف الدرر', 'en': 'Kashef Al-Durar'},
    'home_header': {'ar': 'المحتوى الديني', 'en': 'Religious Content'},
    'settings': {'ar': 'الإعدادات', 'en': 'Settings'},
    'language': {'ar': 'اللغة', 'en': 'Language'},
    'lang_ar': {'ar': 'العربي', 'en': 'Arabic'},
    'lang_en': {'ar': 'الإنجليزي', 'en': 'English'},
    'coming_soon': {'ar': 'الميزة دي بنجهّزها وهتنزل قريب إن شاء الله', 'en': 'This feature is being prepared and will arrive soon'},

    // التحميل: نفس الجملة في كل مكان عشان المستخدم يعرف إيه اللي بيحصل
    'downloading': {'ar': 'بيتحمّل…', 'en': 'Downloading…'},
    'offline_needed': {
      'ar': 'مفيش نت دلوقتي. الجزء ده محتاج يتحمّل مرة واحدة بس، وصّل النت وجرّب تاني.',
      'en': 'No internet right now. This part needs a one-time download — connect and try again.'
    },
    'offline_radio': {
      'ar': 'الإذاعة محتاجة نت. باقي التطبيق شغال عادي من غيره.',
      'en': 'The radio needs internet. The rest of the app works fine without it.'
    },
    'retry': {'ar': 'جرّب تاني', 'en': 'Try again'},

    // التحديث: اختياري دايمًا، فيه زرار «بعدين» في كل الحالات
    'update_title': {'ar': 'فيه نسخة جديدة', 'en': 'A new version is available'},
    'update_default': {
      'ar': 'نزلت نسخة جديدة فيها تحسينات. تقدر تحدّث دلوقتي أو بعدين.',
      'en': 'A new version with improvements is out. Update now or later.'
    },
    'update_now': {'ar': 'حدّث', 'en': 'Update'},
    'update_later': {'ar': 'بعدين', 'en': 'Later'},

    // المميزات (العنوان + السطر الصغير تحته)
    'f_quran_audio': {'ar': 'القرآن الكريم', 'en': 'The Holy Quran'},
    'f_quran_audio_sub': {'ar': '114 سورة بالصوت', 'en': '114 surahs, audio'},
    'f_morning': {'ar': 'أذكار الصباح', 'en': 'Morning Adhkar'},
    'f_morning_sub': {'ar': 'أذكار أول اليوم', 'en': 'Start-of-day remembrance'},
    'f_evening': {'ar': 'أذكار المساء', 'en': 'Evening Adhkar'},
    'f_evening_sub': {'ar': 'أذكار آخر اليوم', 'en': 'End-of-day remembrance'},
    'f_hisn': {'ar': 'حصن المسلم', 'en': 'Fortress of the Muslim'},
    'f_hisn_sub': {'ar': 'أدعية لكل موقف', 'en': 'Supplications for every moment'},
    'f_fadail': {'ar': 'فضائل الأعمال', 'en': 'Virtues of Deeds'},
    'f_fadail_sub': {'ar': 'فضائل مرتبة بالموضوع', 'en': 'Virtues by topic'},
    'f_nawawi': {'ar': 'الأربعون النووية', 'en': 'Forty Hadith of Nawawi'},
    'f_nawawi_sub': {'ar': '42 حديث', 'en': '42 hadiths'},
    'f_islam': {'ar': 'الدين الإسلامي', 'en': 'Learn Islam'},
    'f_islam_sub': {'ar': 'أبواب تعليمية', 'en': 'Learning chapters'},
    'f_library': {'ar': 'مكتبة الكتب', 'en': 'Book Library'},
    'f_library_sub': {'ar': 'قراءة وحفظ ومتابعة', 'en': 'Read, save and track'},
    'f_calculator': {'ar': 'الحاسبة الشرعية', 'en': 'Islamic Calculator'},
    'f_calculator_sub': {'ar': 'الزكاة والمواريث', 'en': 'Zakat and inheritance'},
    'f_tasbeeh': {'ar': 'السبحة المليونية', 'en': 'Million Tasbeeh'},
    'f_tasbeeh_sub': {'ar': 'سبّح مع الناس كلها', 'en': 'Glorify together'},
    'f_radio': {'ar': 'إذاعة القرآن الكريم', 'en': 'Quran Radio'},
    'f_radio_sub': {'ar': 'بث مباشر', 'en': 'Live stream'},

    // السبحة
    'tasbeeh_mine': {'ar': 'تسبيحاتك', 'en': 'Your count'},
    'tasbeeh_all': {'ar': 'تسبيحات الناس كلها', 'en': 'Everyone\'s count'},
    'tasbeeh_tap': {'ar': 'اضغط للتسبيح', 'en': 'Tap to glorify'},
    'tasbeeh_reset': {'ar': 'تصفير عدّادك', 'en': 'Reset your counter'},
    'tasbeeh_offline': {
      'ar': 'من غير نت: تسبيحاتك بتتحفظ وهتتضاف للعدّاد الكبير أول ما النت يرجع',
      'en': 'Offline: your count is saved and will be added to the total when you\'re back online'
    },

    // الإذاعة
    'radio_play': {'ar': 'تشغيل', 'en': 'Play'},
    'radio_stop': {'ar': 'إيقاف', 'en': 'Stop'},
    'radio_loading': {'ar': 'بيوصل للإذاعة…', 'en': 'Connecting…'},
    'radio_not_set': {'ar': 'رابط الإذاعة لسه ما اتحطش', 'en': 'Radio link is not set yet'},
      'f_prayer': {'ar': 'مواقيت الصلاة', 'en': 'Prayer Times'},
    'f_prayer_sub': {'ar': 'الأذان والعدّ التنازلي', 'en': 'Adhan and countdown'},
    'tasbeeh_today': {'ar': 'النهارده', 'en': 'Today'},
    'tasbeeh_rounds': {'ar': 'دورات', 'en': 'Rounds'},
    'tasbeeh_goal': {'ar': 'الهدف', 'en': 'Goal'},
    'tasbeeh_laps': {'ar': 'اتختم', 'en': 'Completed'},

    // المواقيت
    'p_fajr': {'ar': 'الفجر', 'en': 'Fajr'},
    'p_sunrise': {'ar': 'الشروق', 'en': 'Sunrise'},
    'p_dhuhr': {'ar': 'الظهر', 'en': 'Dhuhr'},
    'p_asr': {'ar': 'العصر', 'en': 'Asr'},
    'p_maghrib': {'ar': 'المغرب', 'en': 'Maghrib'},
    'p_isha': {'ar': 'العشاء', 'en': 'Isha'},
    'am': {'ar': 'ص', 'en': 'AM'},
    'pm': {'ar': 'م', 'en': 'PM'},
    'next_prayer': {'ar': 'الصلاة الجاية', 'en': 'Next prayer'},
    'adhan_title': {'ar': 'حان الآن موعد أذان', 'en': 'It is time for'},
    'adhan_alerts': {'ar': 'تنبيه الأذان', 'en': 'Adhan alerts'},
    'adhan_alerts_sub': {'ar': 'تنبيه في وقت كل صلاة حتى والتطبيق مقفول', 'en': 'An alert at each prayer, even when the app is closed'},
    'pinned_bar': {'ar': 'إشعار ثابت بالمواقيت', 'en': 'Pinned prayer bar'},
    'pinned_bar_sub': {'ar': 'الصلاة الجاية دايمًا قدامك في الإشعارات', 'en': 'Next prayer always in your notifications'},
    'calc_method': {'ar': 'طريقة الحساب', 'en': 'Calculation method'},
    'hanafi_asr': {'ar': 'العصر على المذهب الحنفي', 'en': 'Hanafi Asr'},
    'method_egypt': {'ar': 'الهيئة المصرية العامة للمساحة', 'en': 'Egyptian General Authority of Survey'},
    'method_makkah': {'ar': 'أم القرى (مكة المكرمة)', 'en': 'Umm Al-Qura (Makkah)'},
    'method_mwl': {'ar': 'رابطة العالم الإسلامي', 'en': 'Muslim World League'},
    'method_karachi': {'ar': 'جامعة العلوم الإسلامية بكراتشي', 'en': 'University of Islamic Sciences, Karachi'},
    'method_isna': {'ar': 'الجمعية الإسلامية لأمريكا الشمالية', 'en': 'ISNA (North America)'},
    'method_dubai': {'ar': 'الإمارات (دبي)', 'en': 'UAE (Dubai)'},
    'method_kuwait': {'ar': 'الكويت', 'en': 'Kuwait'},
    'loc_detect': {'ar': 'حدد مكاني', 'en': 'Locate me'},
    'loc_pick': {'ar': 'اختار مدينة', 'en': 'Pick a city'},
    'loc_current': {'ar': 'مكاني الحالي', 'en': 'My location'},
    'loc_gps_off': {'ar': 'شغّل الـ GPS في الموبايل وجرّب تاني، أو اختار مدينتك', 'en': 'Turn on GPS and try again, or pick your city'},
    'loc_denied': {'ar': 'إذن المكان مقفول. اختار مدينتك من القائمة', 'en': 'Location permission is off. Pick your city from the list'},
    'loc_failed': {'ar': 'معرفناش نحدد مكانك، اختار مدينتك من القائمة', 'en': 'Could not find your location — pick your city'},

    // الإعدادات
    'theme': {'ar': 'الشكل', 'en': 'Appearance'},
    'theme_system': {'ar': 'زي الموبايل', 'en': 'Follow system'},
    'theme_light': {'ar': 'فاتح', 'en': 'Light'},
    'theme_dark': {'ar': 'غامق', 'en': 'Dark'},
  };
}
