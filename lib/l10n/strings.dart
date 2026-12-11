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

    // الحاسبة الشرعية
    'zakat_title': {'ar': 'زكاة المال', 'en': 'Zakat on wealth'},
    'zakat_intro': {
      'ar': 'اكتب اللي عندك، والحاسبة تجمعه وتقارنه بالنصاب',
      'en': 'Enter what you own and the calculator compares the total with the nisab'
    },
    'zakat_cash': {'ar': 'الفلوس (كاش ورصيد في البنك)', 'en': 'Cash and bank balance'},
    'zakat_trade': {'ar': 'قيمة بضاعة التجارة', 'en': 'Value of trade goods'},
    'zakat_gold_grams': {'ar': 'الدهب (بالجرام)', 'en': 'Gold (grams)'},
    'zakat_karat': {'ar': 'العيار', 'en': 'Karat'},
    'zakat_silver_grams': {'ar': 'الفضة (بالجرام)', 'en': 'Silver (grams)'},
    'zakat_prices': {'ar': 'أسعار النهارده', 'en': 'Today\'s prices'},
    'zakat_prices_hint': {
      'ar': 'اكتب سعر الجرام بنفس العملة اللي كتبت بيها الفلوس',
      'en': 'Enter the price per gram in the same currency as your money'
    },
    'zakat_gold_price': {'ar': 'سعر جرام الدهب عيار 24', 'en': 'Price of 1g of 24k gold'},
    'zakat_silver_price': {'ar': 'سعر جرام الفضة', 'en': 'Price of 1g of silver'},
    'zakat_suggested': {'ar': 'سعر استرشادي:', 'en': 'Guide price:'},
    'zakat_basis': {'ar': 'النصاب على', 'en': 'Nisab based on'},
    'zakat_basis_gold': {'ar': 'الدهب (85 جرام)', 'en': 'Gold (85g)'},
    'zakat_basis_silver': {'ar': 'الفضة (595 جرام)', 'en': 'Silver (595g)'},
    'zakat_calc': {'ar': 'احسب', 'en': 'Calculate'},
    'zakat_reset': {'ar': 'امسح', 'en': 'Clear'},
    'zakat_due': {'ar': 'الزكاة المستحقة (2.5%)', 'en': 'Zakat due (2.5%)'},
    'zakat_not_due': {'ar': 'مالك لسه ماوصلش النصاب، فمفيش زكاة', 'en': 'Your wealth is below the nisab, so no zakat is due'},
    'zakat_total': {'ar': 'مجموع مالك', 'en': 'Your total'},
    'zakat_nisab': {'ar': 'النصاب', 'en': 'Nisab'},
    'zakat_need_gold_price': {'ar': 'اكتب سعر جرام الدهب عشان نعرف النصاب', 'en': 'Enter the gold price to work out the nisab'},
    'zakat_need_silver_price': {'ar': 'اكتب سعر جرام الفضة عشان نعرف النصاب', 'en': 'Enter the silver price to work out the nisab'},
    'zakat_need_metal_price': {
      'ar': 'كتبت دهب أو فضة من غير سعرهم، اكتب السعر عشان نحسب قيمتهم',
      'en': 'You entered gold or silver without its price. Enter the price to value it'
    },
    'zakat_invalid': {'ar': 'فيه رقم مش مظبوط، اتأكد من الخانات', 'en': 'One of the numbers isn\'t valid. Check the fields'},
    'zakat_notes': {
      'ar': 'الزكاة بتجب لما المال يوصل النصاب ويعدّي عليه سنة هجرية كاملة. الحاسبة للاسترشاد، ولو عندك ديون أو أسهم أو حالة خاصة اسأل أهل العلم.',
      'en': 'Zakat is due when wealth reaches the nisab and a full lunar year passes on it. This is a guide; for debts, shares or special cases, ask a scholar.'
    },
    'inheritance_title': {'ar': 'حاسبة المواريث', 'en': 'Inheritance calculator'},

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
