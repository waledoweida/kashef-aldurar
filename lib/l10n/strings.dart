/// كل نصوص الواجهة في ملف واحد بالعربي (فصحى) والإنجليزي.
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

  /// «7 آيات» و«286 آية» و«1 ayah» و«7 ayahs»: العدد من 3 لـ 10 بياخد الجمع في العربي
  static String ayahCount(int n) {
    final plural = isAr ? (n >= 3 && n <= 10) : n != 1;
    return '$n ${t(plural ? 'quran_ayah_few' : 'quran_ayah_one')}';
  }

  /// «5 دقائق» و«15 دقيقة»؛ في الإنجليزي «5 minutes»
  static String minutes(int n) {
    if (!isAr) return n == 1 ? '1 minute' : '$n minutes';
    if (n == 1) return 'دقيقة واحدة';
    if (n == 2) return 'دقيقتان';
    final r = n % 100;
    return '$n ${r >= 3 && r <= 10 ? 'دقائق' : 'دقيقة'}';
  }

  /// «3 عناصر» و«20 عنصر» بنفس قاعدة الآيات
  static String itemCount(int n) {
    final plural = isAr ? (n >= 3 && n <= 10) : n != 1;
    return '$n ${t(plural ? 'content_item_few' : 'content_item_one')}';
  }

  /// «مرة واحدة» و«3 مرات» و«33 مرة»؛ في الإنجليزي «3 times»
  static String repeatTimes(int n) {
    if (!isAr) return n == 1 ? 'once' : '$n times';
    if (n == 1) return 'مرة واحدة';
    if (n == 2) return 'مرتين';
    return '$n ${n >= 3 && n <= 10 ? 'مرات' : 'مرة'}';
  }

  static const Map<String, Map<String, String>> all = {
    'app_name': {'ar': 'كاشف الدرر', 'en': 'Kashef Al-Durar'},
    'home_header': {'ar': 'المحتوى الديني', 'en': 'Religious Content'},
    'settings': {'ar': 'الإعدادات', 'en': 'Settings'},
    'language': {'ar': 'اللغة', 'en': 'Language'},
    'lang_ar': {'ar': 'العربية', 'en': 'Arabic'},
    'lang_en': {'ar': 'الإنجليزية', 'en': 'English'},
    'coming_soon': {
      'ar': 'هذه الميزة قيد التجهيز وستتوفر قريبًا إن شاء الله',
      'en': 'This feature is being prepared and will arrive soon'
    },

    // التحميل: نفس الجملة في كل مكان عشان المستخدم يعرف إيه اللي بيحصل
    'downloading': {'ar': 'جارٍ التحميل…', 'en': 'Downloading…'},
    'offline_needed': {
      'ar': 'لا يوجد اتصال بالإنترنت الآن. يحتاج هذا الجزء إلى التحميل مرة واحدة فقط، اتصل بالإنترنت وحاول مرة أخرى.',
      'en': 'No internet right now. This part needs a one-time download — connect and try again.'
    },
    'offline_radio': {
      'ar': 'الإذاعة تحتاج إلى اتصال بالإنترنت، وبقية التطبيق تعمل بدونه.',
      'en': 'The radio needs internet. The rest of the app works fine without it.'
    },
    'retry': {'ar': 'حاول مرة أخرى', 'en': 'Try again'},

    // التحديث: اختياري دايمًا، فيه زرار «بعدين» في كل الحالات
    'update_title': {'ar': 'يوجد إصدار جديد', 'en': 'A new version is available'},
    'update_default': {
      'ar': 'صدر إصدار جديد يتضمن تحسينات. يمكنك التحديث الآن أو لاحقًا.',
      'en': 'A new version with improvements is out. Update now or later.'
    },
    'update_now': {'ar': 'تحديث', 'en': 'Update'},
    'update_later': {'ar': 'لاحقًا', 'en': 'Later'},

    // المميزات (العنوان + السطر الصغير تحته)
    'f_quran': {'ar': 'القرآن الكريم', 'en': 'The Holy Quran'},
    'f_quran_sub': {'ar': 'اقرأ واستمع إلى 114 سورة', 'en': 'Read and listen, 114 surahs'},
    'f_morning': {'ar': 'أذكار الصباح', 'en': 'Morning Adhkar'},
    'f_morning_sub': {'ar': 'أذكار أول اليوم', 'en': 'Start-of-day remembrance'},
    'f_evening': {'ar': 'أذكار المساء', 'en': 'Evening Adhkar'},
    'f_evening_sub': {'ar': 'أذكار آخر اليوم', 'en': 'End-of-day remembrance'},
    'f_hisn': {'ar': 'حصن المسلم', 'en': 'Fortress of the Muslim'},
    'f_hisn_sub': {'ar': 'أدعية لكل موقف', 'en': 'Supplications for every moment'},
    'f_nawawi': {'ar': 'الأربعون النووية', 'en': 'Forty Hadith of Nawawi'},
    'f_nawawi_sub': {'ar': '42 حديثًا', 'en': '42 hadiths'},
    'f_calculator': {'ar': 'الحاسبة الشرعية', 'en': 'Islamic Calculator'},
    'f_calculator_sub': {'ar': 'الزكاة والمواريث', 'en': 'Zakat and inheritance'},
    'f_tasbeeh': {'ar': 'السبحة', 'en': 'Tasbeeh'},
    'f_tasbeeh_sub': {'ar': 'أذكارك وعددها وإحصاءاتها', 'en': 'Your dhikr, counts and stats'},
    'f_qibla': {'ar': 'القبلة', 'en': 'Qibla'},
    'f_qibla_sub': {'ar': 'بوصلة لاتجاه الكعبة', 'en': 'Compass to the Kaaba'},
    'f_radio': {'ar': 'إذاعة القرآن الكريم', 'en': 'Quran Radio'},
    'f_radio_sub': {'ar': 'بث مباشر', 'en': 'Live stream'},

    // السبحة
    'tasbeeh_tap': {'ar': 'اضغط للتسبيح', 'en': 'Tap to glorify'},
    'tasbeeh_reset': {'ar': 'تصفير الدورة', 'en': 'Reset this round'},
    'tasbeeh_add': {'ar': 'ذكر جديد', 'en': 'New dhikr'},
    'tasbeeh_add_title': {'ar': 'أضف ذكرك', 'en': 'Add your dhikr'},
    'tasbeeh_add_hint': {'ar': 'اكتب الذكر كما تقوله', 'en': 'Write the dhikr as you say it'},
    'tasbeeh_edit': {'ar': 'تعديل الذكر', 'en': 'Edit dhikr'},
    'tasbeeh_delete': {'ar': 'حذف الذكر', 'en': 'Delete dhikr'},
    'tasbeeh_delete_q': {
      'ar': 'سيُحذف هذا الذكر مع كل عدّه وإحصاءاته. هل أنت متأكد؟',
      'en': 'This dhikr and all its counts and stats will be deleted. Are you sure?'
    },
    'tasbeeh_save': {'ar': 'حفظ', 'en': 'Save'},
    'tasbeeh_cancel': {'ar': 'إلغاء', 'en': 'Cancel'},
    'tasbeeh_empty_text': {'ar': 'اكتب الذكر أولًا', 'en': 'Write the dhikr first'},
    'tasbeeh_dup': {'ar': 'هذا الذكر موجود من قبل', 'en': 'This dhikr is already there'},
    'tasbeeh_stats': {'ar': 'إحصاءاتي', 'en': 'My stats'},
    'tasbeeh_all_dhikr': {'ar': 'كل الأذكار', 'en': 'All adhkar'},
    'tasbeeh_yesterday': {'ar': 'أمس', 'en': 'Yesterday'},
    'tasbeeh_week': {'ar': 'آخر 7 أيام', 'en': 'Last 7 days'},
    'tasbeeh_month': {'ar': 'آخر 30 يومًا', 'en': 'Last 30 days'},
    'tasbeeh_year': {'ar': 'آخر سنة', 'en': 'Last year'},
    'tasbeeh_total': {'ar': 'الإجمالي', 'en': 'All time'},
    'tasbeeh_streak': {'ar': 'أيام متتالية', 'en': 'Day streak'},
    'tasbeeh_best': {'ar': 'أفضل يوم', 'en': 'Best day'},
    'tasbeeh_daily': {'ar': 'العدد يومًا بيوم', 'en': 'Day by day'},
    'tasbeeh_7': {'ar': 'أسبوع', 'en': 'Week'},
    'tasbeeh_30': {'ar': 'شهر', 'en': 'Month'},
    'tasbeeh_top': {'ar': 'أكثر أذكارك', 'en': 'Your top adhkar'},
    'tasbeeh_none': {'ar': 'لا يوجد عدّ في هذه الفترة بعد', 'en': 'No counts in this period yet'},
    'tasbeeh_private': {
      'ar': 'عدّك محفوظ على هاتفك فقط ولا يُرسل إلى أحد',
      'en': 'Your counts stay on your phone only'
    },
    'f_salawat': {'ar': 'مليونية الصلاة على النبي ﷺ', 'en': 'A Million Salawat'},
    'f_salawat_sub': {'ar': 'تحدّيك لبلوغ مليون صلاة على النبي', 'en': 'Your challenge to a million salawat'},
    'salawat_tap': {'ar': 'اضغط للصلاة على النبي', 'en': 'Tap to send salawat'},
    'salawat_road': {'ar': 'طريقك إلى المليون', 'en': 'Your road to a million'},
    'salawat_remaining': {'ar': 'المتبقي', 'en': 'Left:'},
    'salawat_millions_done': {'ar': 'مليون ×', 'en': 'Million ×'},
    'salawat_eta': {
      'ar': 'بمعدّلك في آخر 30 يومًا ستُكمل المليون في {date} تقريبًا',
      'en': 'At your last 30 days pace you finish around {date}'
    },
    'salawat_eta_far': {
      'ar': 'لتُكمل المليون خلال عام واحد تحتاج إلى {n} صلاة يوميًا',
      'en': 'To finish within a year you need {n} a day'
    },
    'salawat_goal_of': {'ar': 'هدفك اليوم', 'en': 'Today\'s goal'},
    'salawat_goal_done': {
      'ar': 'أكملت هدفك اليوم، تقبّل الله منك',
      'en': 'You reached today\'s goal, may Allah accept it'
    },
    'salawat_milestone_body': {
      'ar': 'صلاة على النبي ﷺ حتى الآن، تقبّل الله منك',
      'en': 'salawat so far, may Allah accept them'
    },
    'salawat_continue': {'ar': 'متابعة', 'en': 'Continue'},
    'salawat_this_month': {'ar': 'هذا الشهر', 'en': 'This month'},
    'salawat_last_month': {'ar': 'الشهر الماضي', 'en': 'Last month'},
    'salawat_periods': {'ar': 'عدّك في كل فترة', 'en': 'Your count by period'},
    'salawat_goal_streak': {'ar': 'أيام إكمال الهدف', 'en': 'Goal streak'},
    'salawat_milestones': {'ar': 'محطات الطريق', 'en': 'Milestones'},
    'salawat_virtue': {'ar': 'فضل الصلاة على النبي ﷺ', 'en': 'Virtue of salawat'},
    'salawat_settings': {'ar': 'الإعدادات', 'en': 'Settings'},
    'salawat_form': {'ar': 'الصيغة على الزر', 'en': 'Wording on the button'},
    'salawat_daily_goal': {'ar': 'هدفك اليومي', 'en': 'Daily goal'},
    'salawat_custom_goal': {'ar': 'حدد هدفك', 'en': 'Set your goal'},
    'salawat_custom_goal_hint': {'ar': 'عدد الصلوات في اليوم', 'en': 'Salawat per day'},
    'salawat_custom_goal_range': {'ar': 'اكتب رقمًا من 1 إلى 100,000', 'en': 'Enter a number from 1 to 100,000'},
    'save': {'ar': 'حفظ', 'en': 'Save'},
    'salawat_sound': {'ar': 'صوت مع كل ضغطة', 'en': 'Sound on each tap'},
    'salawat_vibrate': {'ar': 'اهتزاز مع كل ضغطة', 'en': 'Vibrate on each tap'},
    'salawat_remind_sub': {'ar': 'تذكير مرة كل يوم في الوقت الذي تختاره', 'en': 'Once a day at a time you choose'},
    'salawat_remind_at': {'ar': 'كل يوم الساعة', 'en': 'Every day at'},
    'salawat_change_time': {'ar': 'تغيير الوقت', 'en': 'Change time'},
    'salawat_remind_title': {'ar': 'صلِّ على النبي ﷺ وأكمل وردك اليوم', 'en': 'Send salawat on the Prophet ﷺ today'},
    'tasbeeh_widget': {'ar': 'تسبيحك اليوم', 'en': 'Your tasbeeh today'},

    // القبلة
    'qibla_facing': {'ar': 'أنت في اتجاه القبلة', 'en': 'You are facing the Qibla'},
    'qibla_turn_right': {'ar': 'استدر يمينًا', 'en': 'Turn right'},
    'qibla_turn_left': {'ar': 'استدر يسارًا', 'en': 'Turn left'},
    'qibla_waiting': {'ar': 'جارٍ تشغيل البوصلة…', 'en': 'Starting the compass…'},
    'qibla_no_sensor': {
      'ar': 'هاتفك لا يحتوي على مستشعر بوصلة، لذا الدائرة ثابتة والشمال في الأعلى. القبلة باتجاه {dir}',
      'en': 'Your phone has no compass sensor, so the dial is fixed with north up. The Qibla is to the {dir}'
    },
    'qibla_calibrate': {
      'ar': 'البوصلة تحتاج إلى معايرة: حرّك الهاتف في الهواء على شكل الرقم 8 عدة مرات',
      'en': 'The compass needs calibrating: move your phone in a figure 8 a few times'
    },
    'qibla_tip': {
      'ar': 'أمسك الهاتف كما تشاء، مسطحًا على كفّك أو قائمًا أمامك، بعيدًا عن الحديد والمغناطيس والأغطية المغناطيسية',
      'en': 'Hold your phone flat or upright in front of you, away from metal, magnets and magnetic cases'
    },
    'qibla_bearing': {'ar': 'اتجاه القبلة', 'en': 'Qibla direction'},
    'qibla_your_heading': {'ar': 'اتجاه هاتفك', 'en': 'Your heading'},
    'qibla_from_north': {'ar': 'من الشمال', 'en': 'from north'},
    'qibla_distance': {'ar': 'المسافة إلى الكعبة', 'en': 'Distance to the Kaaba'},
    'qibla_km': {'ar': 'كيلومتر', 'en': 'kilometres'},
    'qibla_place': {'ar': 'موقعك', 'en': 'Your location'},
    'qibla_update': {'ar': 'حدّد موقعي', 'en': 'Locate me'},
    'qibla_located': {'ar': 'تم تحديد موقعك وضبط القبلة عليه', 'en': 'Location updated and the Qibla adjusted'},
    'qibla_dir_0': {'ar': 'الشمال', 'en': 'north'},
    'qibla_dir_1': {'ar': 'الشمال الشرقي', 'en': 'northeast'},
    'qibla_dir_2': {'ar': 'الشرق', 'en': 'east'},
    'qibla_dir_3': {'ar': 'الجنوب الشرقي', 'en': 'southeast'},
    'qibla_dir_4': {'ar': 'الجنوب', 'en': 'south'},
    'qibla_dir_5': {'ar': 'الجنوب الغربي', 'en': 'southwest'},
    'qibla_dir_6': {'ar': 'الغرب', 'en': 'west'},
    'qibla_dir_7': {'ar': 'الشمال الغربي', 'en': 'northwest'},

    // الإذاعة
    'radio_play': {'ar': 'تشغيل', 'en': 'Play'},
    'radio_stop': {'ar': 'إيقاف', 'en': 'Stop'},
    'radio_loading': {'ar': 'جارٍ الاتصال بالإذاعة…', 'en': 'Connecting…'},
    'radio_brand': {'ar': 'إذاعة\nالقرآن الكريم', 'en': 'إذاعة\nالقرآن الكريم'},
    'radio_tap_to_listen': {'ar': 'اضغط تشغيل لتستمع إلى البث مباشرة', 'en': 'Tap play to listen live'},
    'radio_background_hint': {
      'ar': 'الإذاعة تعمل. يمكنك إغلاق الشاشة أو الخروج من التطبيق وستستمر، والتحكم من الإشعار',
      'en': 'Playing. You can lock the screen or leave the app and it keeps going. Control it from the notification'
    },
    'radio_listening': {'ar': 'تستمع إلى', 'en': 'Listening for'},
    'radio_sleep': {'ar': 'إيقاف تلقائي بعد', 'en': 'Stop automatically after'},
    'radio_sleep_left': {'ar': 'ستتوقف بعد', 'en': 'Stops in'},
    'radio_sleep_cancel': {'ar': 'إلغاء', 'en': 'Cancel'},
    'radio_sleep_15': {'ar': '15 دقيقة', 'en': '15 min'},
    'radio_sleep_30': {'ar': '30 دقيقة', 'en': '30 min'},
    'radio_sleep_60': {'ar': 'ساعة', 'en': '1 hour'},
    'radio_not_set': {'ar': 'رابط الإذاعة لم يُضبط بعد', 'en': 'Radio link is not set yet'},
    'f_prayer': {'ar': 'مواقيت الصلاة', 'en': 'Prayer Times'},
    'f_prayer_sub': {'ar': 'الأذان والعدّ التنازلي', 'en': 'Adhan and countdown'},
    'tasbeeh_today': {'ar': 'اليوم', 'en': 'Today'},

    // الحاسبة الشرعية
    'zakat_title': {'ar': 'زكاة المال', 'en': 'Zakat on wealth'},
    'zakat_intro': {
      'ar': 'أدخل ما تملكه، وستجمعه الحاسبة وتقارنه بالنصاب',
      'en': 'Enter what you own and the calculator compares the total with the nisab'
    },
    'zakat_cash': {'ar': 'النقود (نقدًا ورصيدًا في البنك)', 'en': 'Cash and bank balance'},
    'zakat_trade': {'ar': 'قيمة بضاعة التجارة', 'en': 'Value of trade goods'},
    'zakat_gold_grams': {'ar': 'الذهب (بالجرام)', 'en': 'Gold (grams)'},
    'zakat_karat': {'ar': 'العيار', 'en': 'Karat'},
    'zakat_silver_grams': {'ar': 'الفضة (بالجرام)', 'en': 'Silver (grams)'},
    'zakat_prices': {'ar': 'أسعار اليوم', 'en': 'Today\'s prices'},
    'zakat_prices_hint': {
      'ar': 'نجلب سعر السوق تلقائيًا بالعملة التي تختارها، ويمكنك تعديله إلى سعر محل الصاغة',
      'en': 'We fetch the market price in the currency you pick, and you can change it to your jeweller\'s price'
    },
    'zakat_gold_title': {'ar': 'الذهب', 'en': 'Gold'},
    'zakat_gold_intro': {
      'ar': 'إذا كان لديك أكثر من عيار، فأضف كل عيار ووزنه',
      'en': 'If you own more than one karat, add each karat and its weight'
    },
    'zakat_grams': {'ar': 'الوزن بالجرام', 'en': 'Weight (grams)'},
    'zakat_add_karat': {'ar': 'أضف عيارًا آخر', 'en': 'Add another karat'},
    'zakat_remove_karat': {'ar': 'احذف هذا العيار', 'en': 'Remove this karat'},
    'zakat_karat_price': {'ar': 'سعر جرام عيار', 'en': 'Price of 1g of karat'},
    'zakat_karat_derived': {
      'ar': 'إذا تركته فارغًا نحسبه من سعر عيار 24',
      'en': 'Leave it empty to work it out from the 24k price'
    },
    'zakat_currency': {'ar': 'العملة', 'en': 'Currency'},
    'zakat_prices_loading': {'ar': 'جارٍ جلب أسعار اليوم…', 'en': 'Getting today\'s prices…'},
    'zakat_prices_auto': {'ar': 'سعر السوق العالمي', 'en': 'World market price'},
    'zakat_prices_manual': {'ar': 'أدخلت الأسعار بنفسك', 'en': 'You entered the prices yourself'},
    'zakat_prices_failed': {
      'ar': 'تعذّر جلب الأسعار الآن، أدخلها بنفسك',
      'en': 'Couldn\'t get prices right now. Enter them yourself'
    },
    'zakat_prices_refresh': {'ar': 'سعر السوق', 'en': 'Market price'},
    'zakat_gold_value': {'ar': 'قيمة الذهب', 'en': 'Gold value'},
    'zakat_pure_grams': {'ar': 'جرام خالص', 'en': 'g pure'},
    'zakat_gold_price': {'ar': 'سعر جرام الذهب عيار 24', 'en': 'Price of 1g of 24k gold'},
    'zakat_silver_price': {'ar': 'سعر جرام الفضة', 'en': 'Price of 1g of silver'},
    'zakat_suggested': {'ar': 'سعر استرشادي:', 'en': 'Guide price:'},
    'zakat_basis': {'ar': 'النصاب على', 'en': 'Nisab based on'},
    'zakat_basis_gold': {'ar': 'الذهب (85 جرامًا)', 'en': 'Gold (85g)'},
    'zakat_basis_silver': {'ar': 'الفضة (595 جرامًا)', 'en': 'Silver (595g)'},
    'zakat_calc': {'ar': 'احسب', 'en': 'Calculate'},
    'zakat_reset': {'ar': 'مسح', 'en': 'Clear'},
    'zakat_due': {'ar': 'الزكاة المستحقة (2.5%)', 'en': 'Zakat due (2.5%)'},
    'zakat_not_due': {
      'ar': 'لم يبلغ مالك النصاب بعد، فلا زكاة عليك',
      'en': 'Your wealth is below the nisab, so no zakat is due'
    },
    'zakat_total': {'ar': 'مجموع مالك', 'en': 'Your total'},
    'zakat_nisab': {'ar': 'النصاب', 'en': 'Nisab'},
    'zakat_need_gold_price': {
      'ar': 'أدخل سعر جرام الذهب لمعرفة النصاب',
      'en': 'Enter the gold price to work out the nisab'
    },
    'zakat_need_silver_price': {
      'ar': 'أدخل سعر جرام الفضة لمعرفة النصاب',
      'en': 'Enter the silver price to work out the nisab'
    },
    'zakat_need_metal_price': {
      'ar': 'أدخلت ذهبًا أو فضة دون سعرهما، أدخل السعر لحساب قيمتهما',
      'en': 'You entered gold or silver without its price. Enter the price to value it'
    },
    'zakat_invalid': {
      'ar': 'يوجد رقم غير صحيح، تحقّق من الخانات',
      'en': 'One of the numbers isn\'t valid. Check the fields'
    },
    'zakat_notes': {
      'ar':
          'تجب الزكاة إذا بلغ المال النصاب وحال عليه حول هجري كامل. الحاسبة للاسترشاد، وإن كانت عليك ديون أو لديك أسهم أو حالة خاصة فاسأل أهل العلم.',
      'en':
          'Zakat is due when wealth reaches the nisab and a full lunar year passes on it. This is a guide; for debts, shares or special cases, ask a scholar.'
    },
    'inheritance_title': {'ar': 'حاسبة المواريث', 'en': 'Inheritance calculator'},
    'inheritance_sub': {'ar': 'الفروض والتعصيب والعول والرد', 'en': 'Shares, residue, awl and radd'},
    'inh_disclaimer': {
      'ar':
          'الحاسبة للاسترشاد وتغطي الورثة المشهورين فقط. قبل قسمة التركة فعلًا اعرض المسألة على مختص في المواريث، خاصة إذا وُجدت وصية أو دين أو ذوو أرحام.',
      'en':
          'This is a guide and covers the common heirs only. Before dividing a real estate, show the case to an inheritance specialist, especially if there is a will, a debt or distant relatives.'
    },
    'inh_estate': {'ar': 'التركة (اختياري)', 'en': 'Estate (optional)'},
    'inh_estate_hint': {
      'ar': 'بعد تجهيز الميت وسداد ديونه وتنفيذ وصيته في حدود الثلث',
      'en': 'After funeral costs, debts, and any will up to one third'
    },
    'inh_group_spouse': {'ar': 'الزوج أو الزوجة', 'en': 'Spouse'},
    'inh_group_parents': {'ar': 'الأب والأم والأجداد', 'en': 'Parents and grandparents'},
    'inh_group_children': {'ar': 'الأولاد وأولاد الابن', 'en': 'Children and son\'s children'},
    'inh_group_siblings': {'ar': 'الإخوة والأخوات', 'en': 'Brothers and sisters'},
    'inh_more': {'ar': 'زيادة', 'en': 'Add'},
    'inh_less': {'ar': 'إنقاص', 'en': 'Remove'},
    'heir_husband': {'ar': 'زوج', 'en': 'Husband'},
    'heir_wife': {'ar': 'زوجة', 'en': 'Wife'},
    'heir_father': {'ar': 'أب', 'en': 'Father'},
    'heir_mother': {'ar': 'أم', 'en': 'Mother'},
    'heir_grandfather': {'ar': 'جد (أبو الأب)', 'en': 'Paternal grandfather'},
    'heir_paternalGrandmother': {'ar': 'جدة (أم الأب)', 'en': 'Paternal grandmother'},
    'heir_maternalGrandmother': {'ar': 'جدة (أم الأم)', 'en': 'Maternal grandmother'},
    'heir_son': {'ar': 'ابن', 'en': 'Son'},
    'heir_daughter': {'ar': 'بنت', 'en': 'Daughter'},
    'heir_sonsSon': {'ar': 'ابن ابن', 'en': 'Son\'s son'},
    'heir_sonsDaughter': {'ar': 'بنت ابن', 'en': 'Son\'s daughter'},
    'heir_fullBrother': {'ar': 'أخ شقيق', 'en': 'Full brother'},
    'heir_fullSister': {'ar': 'أخت شقيقة', 'en': 'Full sister'},
    'heir_paternalBrother': {'ar': 'أخ لأب', 'en': 'Paternal half-brother'},
    'heir_paternalSister': {'ar': 'أخت لأب', 'en': 'Paternal half-sister'},
    'heir_maternalSibling': {'ar': 'أخ أو أخت لأم', 'en': 'Maternal half-sibling'},
    'inh_result': {'ar': 'نصيب كل وارث', 'en': 'Each heir\'s share'},
    'inh_each': {'ar': 'لكل واحد', 'en': 'each'},
    'inh_fixed': {'ar': 'فرض', 'en': 'Fixed share'},
    'inh_residue': {'ar': 'تعصيب (الباقي)', 'en': 'Residue'},
    'inh_fixed_and_residue': {'ar': 'فرض وتعصيب', 'en': 'Fixed share and residue'},
    'inh_note_awl': {
      'ar': 'زادت الفروض على التركة، فقُسمت بالنسبة (عَوْل).',
      'en': 'The shares added up to more than the estate, so they were reduced in proportion (awl).'
    },
    'inh_note_radd': {
      'ar': 'بقي جزء ولا يوجد عاصب، فرُدّ على أصحاب الفروض عدا الزوجين (رَدّ).',
      'en': 'A remainder was left with no residuary heir, so it went back to the sharers other than the spouse (radd).'
    },
    'inh_note_unassigned': {
      'ar': 'بقي جزء ليس له وارث ممن في الحاسبة، ويذهب إلى ذوي الأرحام أو بيت المال',
      'en': 'Part of the estate has no heir in this calculator. It goes to distant relatives or the public treasury'
    },
    'inh_no_share': {'ar': 'ورثة لم يرثوا شيئًا', 'en': 'Heirs who get nothing'},
    'inh_block_bySon': {'ar': 'محجوب بالابن', 'en': 'Excluded by the son'},
    'inh_block_byMaleDescendant': {'ar': 'محجوب بالابن أو ابن الابن', 'en': 'Excluded by a son or son\'s son'},
    'inh_block_byFather': {'ar': 'محجوب بالأب', 'en': 'Excluded by the father'},
    'inh_block_byGrandfather': {'ar': 'محجوب بالجد', 'en': 'Excluded by the grandfather'},
    'inh_block_byMother': {'ar': 'محجوبة بالأم', 'en': 'Excluded by the mother'},
    'inh_block_byDescendant': {'ar': 'محجوب بالفرع الوارث', 'en': 'Excluded by a descendant heir'},
    'inh_block_byFullBrother': {'ar': 'محجوب بالأخ الشقيق', 'en': 'Excluded by the full brother'},
    'inh_block_bySistersTwoThirds': {
      'ar': 'الأخوات الشقيقات استكملن الثلثين',
      'en': 'The full sisters already took two thirds'
    },
    'inh_block_byDaughtersTwoThirds': {'ar': 'البنات استكملن الثلثين', 'en': 'The daughters already took two thirds'},
    'inh_block_bySisterWithDaughters': {
      'ar': 'محجوب بالأخت الشقيقة لأنها عصبة مع البنات',
      'en': 'Excluded by the full sister, who takes the residue with the daughters'
    },
    'inh_block_noResidue': {
      'ar': 'عاصب ولم يبقَ شيء، أو يوجد عاصب أقرب منه',
      'en': 'A residuary heir with nothing left, or a closer residuary heir exists'
    },
    'inh_problem_none': {'ar': 'اختر الورثة أولًا', 'en': 'Choose the heirs first'},
    'inh_problem_invalid': {
      'ar': 'اختيار غير صحيح: لا يجتمع زوج وزوجة',
      'en': 'This choice isn\'t valid: a husband and a wife can\'t both inherit'
    },
    'inh_problem_grandfatherWithSiblings': {
      'ar': 'مسألة الجد مع الإخوة فيها خلاف مشهور بين العلماء، لذا لا نحسبها. اسأل مختصًا.',
      'en':
          'A grandfather with brothers and sisters is a case scholars differ on, so we don\'t calculate it. Ask a specialist.'
    },
    'inh_problem_musharraka': {
      'ar': 'هذه هي المسألة المشرّكة، وفيها خلاف مشهور بين العلماء، لذا لا نحسبها. اسأل مختصًا.',
      'en':
          'This is the shared case (al-mushtaraka), which scholars differ on, so we don\'t calculate it. Ask a specialist.'
    },

    // المواقيت
    'p_fajr': {'ar': 'الفجر', 'en': 'Fajr'},
    'p_sunrise': {'ar': 'الشروق', 'en': 'Sunrise'},
    'p_dhuhr': {'ar': 'الظهر', 'en': 'Dhuhr'},
    'p_asr': {'ar': 'العصر', 'en': 'Asr'},
    'p_maghrib': {'ar': 'المغرب', 'en': 'Maghrib'},
    'p_isha': {'ar': 'العشاء', 'en': 'Isha'},
    'p_jumuah': {'ar': 'الجمعة', 'en': "Jumu'ah"},
    'home_next_prayer': {'ar': 'الصلاة القادمة', 'en': 'Next prayer'},
    'home_left': {'ar': 'متبقي', 'en': 'Left'},
    'home_now': {'ar': 'الآن', 'en': 'Now'},
    'home_start': {'ar': 'ابدأ', 'en': 'Start'},
    'home_start_morning': {'ar': 'ابدأ أذكار الصباح', 'en': 'Start the morning adhkar'},
    'home_start_evening': {'ar': 'ابدأ أذكار المساء', 'en': 'Start the evening adhkar'},
    'home_after_fajr': {'ar': 'بعد الفجر', 'en': 'After Fajr'},
    'home_after_asr': {'ar': 'بعد العصر', 'en': 'After Asr'},
    'am': {'ar': 'ص', 'en': 'AM'},
    'pm': {'ar': 'م', 'en': 'PM'},
    'next_prayer': {'ar': 'الصلاة القادمة', 'en': 'Next prayer'},
    'adhan_title': {'ar': 'حان الآن موعد أذان', 'en': 'It is time for'},
    'adhan_alerts': {'ar': 'تنبيه الأذان', 'en': 'Adhan alerts'},
    'adhan_alerts_sub': {
      'ar': 'تنبيه في وقت كل صلاة حتى والتطبيق مغلق',
      'en': 'An alert at each prayer, even when the app is closed'
    },
    'adhan_voice': {'ar': 'صوت الأذان', 'en': 'Adhan voice'},
    'adhan_stop': {'ar': 'إيقاف الأذان', 'en': 'Stop adhan'},
    'adhan_silent': {'ar': 'الأذان والهاتف صامت', 'en': 'Adhan when the phone is silent'},
    'adhan_silent_sub': {
      'ar': 'يؤذن بصوت المنبه حتى إن كان الهاتف على الوضع الصامت أو الاهتزاز',
      'en': 'Plays at alarm volume even on silent or vibrate'
    },
    'adhan_fix_notif': {'ar': 'الإشعارات متوقفة لهذا التطبيق', 'en': 'Notifications are off for this app'},
    'adhan_fix_notif_sub': {
      'ar': 'لن يظهر الأذان حتى تفعّلها. اضغط هنا لفتح الإعدادات.',
      'en': 'The adhan cannot show until you turn them on. Tap to open settings.'
    },
    'adhan_fix_exact': {'ar': 'اسمح بالمنبهات الدقيقة', 'en': 'Allow exact alarms'},
    'adhan_fix_exact_sub': {
      'ar': 'بدون هذا الإذن قد يتأخر الأذان عدة دقائق. اضغط ثم فعّل «المنبهات والتذكيرات».',
      'en': 'Without it the adhan can be minutes late. Tap and turn on «Alarms & reminders».'
    },
    'adhan_fix_battery': {'ar': 'استثنِ التطبيق من توفير البطارية', 'en': 'Exclude the app from battery saving'},
    'adhan_fix_battery_sub': {
      'ar':
          'بعض الهواتف توقف الأذان لتوفير البطارية. اضغط، ثم من «البطارية» اختر «بلا قيود»، وفي هواتف شاومي فعّل «التشغيل التلقائي».',
      'en':
          'Some phones stop the adhan to save battery. Tap, then set Battery to «Unrestricted» (on Xiaomi also turn on «Autostart»).'
    },
    'adhan_test': {'ar': 'تجربة الأذان', 'en': 'Test the adhan'},
    'adhan_test_sub': {
      'ar': 'يؤذن بعد 30 ثانية بالطريقة نفسها التي يؤذن بها وقت الصلاة',
      'en': 'Plays in 30 seconds, exactly as it does at prayer time'
    },
    'adhan_test_set': {
      'ar': 'سيؤذن بعد 30 ثانية. يمكنك قفل الشاشة الآن.',
      'en': 'The adhan plays in 30 seconds. You can lock the screen now.'
    },
    'voice_system': {'ar': 'صوت الإشعارات المعتاد', 'en': 'Default notification sound'},
    'voice_system_sub': {'ar': 'نغمة الإشعارات في الهاتف', 'en': "Your phone's notification tone"},
    'voice_makkah': {'ar': 'الحرم المكي', 'en': 'Makkah'},
    'voice_makkah_sub': {'ar': 'تسجيل من المسجد الحرام بمكة المكرمة', 'en': 'Recorded at the Grand Mosque in Makkah'},
    'voice_madinah': {'ar': 'المسجد النبوي', 'en': 'Madinah'},
    'voice_madinah_sub': {
      'ar': 'تسجيل من المسجد النبوي بالمدينة المنورة',
      'en': "Recorded at the Prophet's Mosque in Madinah"
    },
    'voice_calm': {'ar': 'أذان هادئ', 'en': 'Calm adhan'},
    'voice_calm_sub': {'ar': 'صوت خاشع وهادئ', 'en': 'A soft, calm voice'},
    'voice_aaqib': {'ar': 'عاقب عزيز', 'en': 'Aaqib Azeez'},
    'voice_aaqib_sub': {'ar': 'بصوت المؤذن عاقب عزيز', 'en': 'By the muezzin Aaqib Azeez'},
    'voice_classic': {'ar': 'أذان تقليدي', 'en': 'Classic adhan'},
    'voice_classic_sub': {'ar': 'تسجيل أذان تقليدي', 'en': 'A traditional recording'},
    'voice_sabah': {'ar': 'صباح فخري', 'en': 'Sabah Fakhri'},
    'voice_sabah_sub': {'ar': 'بصوت صباح فخري', 'en': 'By Sabah Fakhri'},
    'voice_listen': {'ar': 'استمع إلى الصوت', 'en': 'Listen'},
    'voice_stop': {'ar': 'إيقاف', 'en': 'Stop'},
    'voice_note': {
      'ar': 'يعمل الأذان بصوت الإشعارات، لذا يحترم الوضع الصامت. ويمكنك إيقافه من زر «إيقاف الأذان» في الإشعار.',
      'en':
          'The adhan plays as a notification, so silent mode mutes it. Tap "Stop adhan" on the notification to stop it.',
    },
    'voice_none': {
      'ar':
          'تُضاف أصوات المؤذنين وقت بناء الإصدار، وهذا الإصدار لا يتضمن أصواتًا، لذا يعمل الأذان بصوت الإشعارات المعتاد.',
      'en': 'Muezzin voices are added when the app is built. This build has none, so the adhan uses the default sound.',
    },
    'voice_credits': {'ar': 'مصادر التسجيلات وتراخيصها', 'en': 'Recording sources and licences'},
    'voice_credits_sub': {
      'ar': 'كل التسجيلات من Wikimedia Commons بتراخيص حرة. اسم الملف وصاحبه والترخيص:',
      'en': 'All recordings are from Wikimedia Commons under free licences. File, author and licence:',
    },
    'pinned_bar': {'ar': 'إشعار ثابت بالمواقيت', 'en': 'Pinned prayer bar'},
    'pinned_bar_sub': {
      'ar': 'الصلاة القادمة أمامك دائمًا في الإشعارات',
      'en': 'Next prayer always in your notifications'
    },
    'calc_method': {'ar': 'طريقة الحساب', 'en': 'Calculation method'},
    'hanafi_asr': {'ar': 'العصر على المذهب الحنفي', 'en': 'Hanafi Asr'},
    'method_egypt': {'ar': 'الهيئة المصرية العامة للمساحة', 'en': 'Egyptian General Authority of Survey'},
    'method_makkah': {'ar': 'أم القرى (مكة المكرمة)', 'en': 'Umm Al-Qura (Makkah)'},
    'method_mwl': {'ar': 'رابطة العالم الإسلامي', 'en': 'Muslim World League'},
    'method_karachi': {'ar': 'جامعة العلوم الإسلامية بكراتشي', 'en': 'University of Islamic Sciences, Karachi'},
    'method_isna': {'ar': 'الجمعية الإسلامية لأمريكا الشمالية', 'en': 'ISNA (North America)'},
    'method_dubai': {'ar': 'الإمارات (دبي)', 'en': 'UAE (Dubai)'},
    'method_kuwait': {'ar': 'الكويت', 'en': 'Kuwait'},
    'loc_detect': {'ar': 'حدّد موقعي', 'en': 'Locate me'},
    'loc_pick': {'ar': 'اختر مدينة', 'en': 'Pick a city'},
    'loc_current': {'ar': 'موقعي الحالي', 'en': 'My location'},
    'loc_gps_off': {
      'ar': 'شغّل الـ GPS في الهاتف وحاول مرة أخرى، أو اختر مدينتك',
      'en': 'Turn on GPS and try again, or pick your city'
    },
    'loc_denied': {
      'ar': 'إذن الموقع مغلق. اختر مدينتك من القائمة',
      'en': 'Location permission is off. Pick your city from the list'
    },
    'loc_failed': {
      'ar': 'تعذّر تحديد موقعك، اختر مدينتك من القائمة',
      'en': 'Could not find your location — pick your city'
    },

    // القرآن الكريم (صوت)
    'quran_reciter': {'ar': 'القارئ', 'en': 'Reciter'},
    'quran_tab_read': {'ar': 'المصحف', 'en': 'Mushaf'},
    'quran_tab_listen': {'ar': 'الاستماع', 'en': 'Listen'},
    'quran_pick_reciter': {'ar': 'اختر القارئ', 'en': 'Choose a reciter'},
    'quran_ayah': {'ar': 'الآية', 'en': 'Ayah'},
    'quran_ayah_one': {'ar': 'آية', 'en': 'ayah'},
    'quran_ayah_few': {'ar': 'آيات', 'en': 'ayahs'},
    'quran_bismillah': {'ar': 'البسملة', 'en': 'Basmala'},
    'quran_meccan': {'ar': 'مكية', 'en': 'Meccan'},
    'quran_medinan': {'ar': 'مدنية', 'en': 'Medinan'},
    'quran_download': {'ar': 'حمّل السورة لتستمع إليها دون إنترنت', 'en': 'Download the surah to listen offline'},
    'quran_downloaded': {'ar': 'محمّلة على الهاتف', 'en': 'Saved on your phone'},
    'quran_cancel_download': {'ar': 'إلغاء التحميل', 'en': 'Cancel download'},
    'quran_downloads': {'ar': 'التحميلات', 'en': 'Downloads'},
    'quran_downloads_empty': {
      'ar': 'لم تحمّل أي سورة بعد. اضغط زر التحميل بجانب السورة لتستمع إليها دون إنترنت.',
      'en': 'Nothing downloaded yet. Tap the download button next to a surah to listen offline.'
    },
    'quran_used_space': {'ar': 'المساحة المستخدمة', 'en': 'Storage used'},
    'quran_surahs_saved': {'ar': 'سورة محمّلة', 'en': 'surahs saved'},
    'quran_delete': {'ar': 'حذف', 'en': 'Delete'},
    'quran_delete_reciter': {'ar': 'احذف كل تلاوات هذا القارئ', 'en': 'Delete everything for this reciter'},
    'quran_delete_confirm': {
      'ar': 'هل أنت متأكد من الحذف؟ ستحتاج إلى الإنترنت لتحميلها مرة أخرى.',
      'en': 'Delete? You will need internet to download again.'
    },
    'cancel': {'ar': 'لا', 'en': 'Cancel'},
    'quran_resume': {'ar': 'تابع من آخر موضع', 'en': 'Continue where you left off'},
    'quran_play': {'ar': 'تشغيل', 'en': 'Play'},
    'quran_pause': {'ar': 'إيقاف مؤقت', 'en': 'Pause'},
    'quran_next': {'ar': 'السورة التالية', 'en': 'Next surah'},
    'quran_prev': {'ar': 'السورة السابقة', 'en': 'Previous surah'},
    'quran_repeat': {'ar': 'تكرار السورة', 'en': 'Repeat surah'},
    'quran_close': {'ar': 'إغلاق المشغّل', 'en': 'Close player'},
    'quran_sleep': {'ar': 'مؤقّت النوم', 'en': 'Sleep timer'},
    'quran_sleep_off': {'ar': 'بدون مؤقّت', 'en': 'Off'},
    'quran_minutes': {'ar': 'دقيقة', 'en': 'min'},
    'quran_sleep_left': {'ar': 'سيتوقف بعد', 'en': 'Stops in'},
    'quran_play_failed': {
      'ar': 'تعذّر تشغيل التلاوة. دون إنترنت تعمل السور المحمّلة فقط.',
      'en': 'Could not play the recitation. Offline, only downloaded surahs play.'
    },
    'quran_download_offline': {
      'ar': 'توقف التحميل لعدم وجود إنترنت. ما تم تحميله محفوظ، اتصل بالإنترنت وأكمل.',
      'en': 'The download stopped because there is no internet. What finished is saved — reconnect to continue.'
    },
    'audio_unavailable': {
      'ar': 'الصوت غير متاح على هذا الجهاز الآن',
      'en': 'Audio is not available on this device right now'
    },
    'quran_sources': {
      'ar': 'التلاوات: EveryAyah.com — فهرس السور: Tanzil.net',
      'en': 'Recitations: EveryAyah.com — Surah index: Tanzil.net'
    },

    // المحتوى الشرعي (الأذكار وحصن المسلم والأربعين والفضائل والدين الإسلامي)
    'content_preparing': {
      'ar': 'يُنقل هذا المحتوى الآن من مصدر موثّق',
      'en': 'This content is being copied from a verified source'
    },
    'content_preparing_sub': {
      'ar': 'ننقل كل نص بحروفه وتشكيله مع مصدره، وسيصلك في تحديث قريب إن شاء الله',
      'en': 'Every text is copied letter by letter with its source. It will arrive in an update soon'
    },
    'content_left': {'ar': 'الباقي', 'en': 'Remaining'},
    'content_done': {'ar': 'تمت قراءته', 'en': 'Read'},
    'content_mark_read': {'ar': 'قرأته', 'en': 'Mark as read'},
    'content_all_done': {'ar': 'أتممت كل الأذكار، تقبّل الله', 'en': 'All done. May Allah accept'},
    'content_reset': {'ar': 'ابدأ من جديد', 'en': 'Start over'},
    'content_favorite': {'ar': 'المفضّلة', 'en': 'Favorite'},
    'content_favorites': {'ar': 'المفضّلة', 'en': 'Favorites'},
    'content_no_favorites': {
      'ar': 'لا يوجد شيء في المفضّلة بعد. اضغط النجمة بجانب أي نص ليُحفظ هنا',
      'en': 'Nothing here yet. Tap the star next to any text to save it here'
    },
    'content_copy': {'ar': 'نسخ', 'en': 'Copy'},
    'content_copied': {'ar': 'نُسخ النص مع مصدره', 'en': 'Copied with its source'},
    'content_share': {'ar': 'مشاركة', 'en': 'Share'},
    'content_search': {'ar': 'ابحث دون تشكيل…', 'en': 'Search…'},
    'content_no_results': {'ar': 'لم نجد شيئًا بهذه الكلمة', 'en': 'No results for that word'},
    'content_source': {'ar': 'المصدر:', 'en': 'Source:'},
    'content_memorized': {'ar': 'حفظته', 'en': 'Memorized'},
    'content_section_done': {'ar': 'أتممت الباب', 'en': 'I finished this lesson'},
    'content_section_finished': {'ar': 'انتهى هذا الباب', 'en': 'Lesson finished'},
    'adhkar_remind': {'ar': 'تذكير يومي', 'en': 'Daily reminder'},
    'pr_remind_section': {'ar': 'تذكيرات الصلاة', 'en': 'Prayer reminders'},
    'pr_before': {'ar': 'تذكير قبل الأذان', 'en': 'Reminder before the adhan'},
    'pr_before_sub': {'ar': 'قبل كل أذان بـ {m}', 'en': '{m} before each adhan'},
    'pr_before_title': {'ar': 'بقي {m} على أذان {p}', 'en': '{m} until the {p} adhan'},
    'pr_before_body': {'ar': 'تهيّأ للصلاة', 'en': 'Get ready for the prayer'},
    'pr_after': {'ar': 'تذكير بعد الصلاة', 'en': 'Reminder after the prayer'},
    'pr_after_sub': {'ar': 'بعد كل أذان بـ {m}', 'en': '{m} after each adhan'},
    'pr_after_title': {'ar': 'هل صلّيت {p}؟', 'en': 'Have you prayed {p}?'},
    'pr_after_body': {'ar': 'لا تنسَ أذكار ما بعد الصلاة', 'en': "Don't forget the adhkar after the prayer"},
    'salawat_notif': {'ar': 'إشعار الصلاة على النبي ﷺ', 'en': 'Salawat notification'},
    'pr_before_voice': {'ar': 'بصوت «اقتربت صلاة …»', 'en': 'Spoken "prayer time is near"'},
    'pr_before_voice_sub': {
      'ar': 'لكل صلاة صوتها، وإن أوقفته فبصوت الإشعارات العادي',
      'en': 'Each prayer has its own voice; off uses the normal notification sound'
    },
    'pr_before_channel': {'ar': 'تذكير صلاة {p}', 'en': '{p} prayer reminder'},
    'sw_sound': {'ar': 'صوت الإشعار', 'en': 'Notification sound'},
    'sw_sound_voice': {'ar': '«صلّوا على النبي»', 'en': 'Spoken reminder'},
    'sw_sound_tone': {'ar': 'نغمة هادئة', 'en': 'Soft tone'},
    'sw_sound_notif': {'ar': 'صوت الإشعارات العادي', 'en': 'Normal notification sound'},
    'voice_custom': {'ar': 'صوتي الخاص', 'en': 'My own sound'},
    'voice_custom_sub': {
      'ar': 'محفوظ على هذا الجهاز فقط، ويتوقف الأذان بعد 7 دقائق إن كان أطول',
      'en': 'Saved on this device only; the adhan stops after 7 minutes if longer'
    },
    'voice_custom_section': {'ar': 'صوت من جهازك', 'en': 'A sound from your device'},
    'voice_custom_section_sub': {
      'ar': 'اختر ملفًا صوتيًا من هاتفك ليكون صوت الأذان. يبقى على هذا الجهاز فقط ولا يُرفع إلى أي مكان.',
      'en': 'Pick an audio file from your phone as the adhan. It stays on this device only and is never uploaded.'
    },
    'voice_pick': {'ar': 'اختر صوتًا من جهازك', 'en': 'Pick a sound from your device'},
    'voice_pick_again': {'ar': 'استبدل الصوت', 'en': 'Replace the sound'},
    'voice_custom_remove': {'ar': 'احذف الصوت', 'en': 'Remove the sound'},
    'voice_custom_saved': {'ar': 'صار صوتك هو صوت الأذان', 'en': 'Your sound is now the adhan'},
    'voice_err_too_big': {'ar': 'الملف أكبر من 20 ميجابايت', 'en': 'The file is larger than 20 MB'},
    'voice_err_not_audio': {
      'ar': 'تعذّر تشغيل هذا الملف، اختر ملفًا صوتيًا آخر',
      'en': "That file can't be played, pick another audio file"
    },
    'voice_err_no_picker': {'ar': 'لا يوجد تطبيق ملفات لاختيار الصوت', 'en': 'No file app to pick the sound from'},
    'sw_every_0': {'ar': 'مرة في اليوم', 'en': 'Once a day'},
    'sw_every_1': {'ar': 'كل ساعة', 'en': 'Every hour'},
    'sw_every_2': {'ar': 'كل ساعتين', 'en': 'Every 2 hours'},
    'sw_every_3': {'ar': 'كل 3 ساعات', 'en': 'Every 3 hours'},
    'sw_every_window': {'ar': 'من 9 صباحًا إلى 9 مساءً', 'en': 'from 9 AM to 9 PM'},
    'adhkar_remind_morning': {'ar': 'وقت أذكار الصباح', 'en': 'Time for the morning adhkar'},
    'adhkar_remind_evening': {'ar': 'وقت أذكار المساء', 'en': 'Time for the evening adhkar'},
    'adhkar_remind_on': {'ar': 'سأذكّرك كل يوم', 'en': 'You will be reminded daily'},
    'adhkar_remind_off': {'ar': 'أُوقف التذكير', 'en': 'Reminder turned off'},
    'adhkar_remind_morning_sub': {'ar': 'بعد الفجر بنصف ساعة', 'en': '30 minutes after Fajr'},
    'adhkar_remind_evening_sub': {'ar': 'بعد العصر بربع ساعة', 'en': '15 minutes after Asr'},
    'content_item_one': {'ar': 'عنصر', 'en': 'item'},
    'content_item_few': {'ar': 'عناصر', 'en': 'items'},
    'adhkar_of': {'ar': 'من', 'en': 'of'},
    'adhkar_finished': {'ar': 'انتهيت', 'en': 'Done'},
    'adhkar_prev': {'ar': 'الذكر السابق', 'en': 'Previous'},
    'adhkar_next': {'ar': 'الذكر التالي', 'en': 'Next'},
    'adhkar_font_larger': {'ar': 'تكبير الخط', 'en': 'Larger text'},
    'adhkar_font_smaller': {'ar': 'تصغير الخط', 'en': 'Smaller text'},
    'adhkar_hide_tashkeel': {'ar': 'إخفاء التشكيل', 'en': 'Hide diacritics'},
    'adhkar_takhreej': {'ar': 'التخريج', 'en': 'Reference'},
    'adhkar_accept': {'ar': 'تقبّل الله منك', 'en': 'May Allah accept from you'},
    'adhkar_completed': {'ar': 'أتممت', 'en': 'You completed'},
    'adhkar_again': {'ar': 'من البداية', 'en': 'Again'},
    'adhkar_close': {'ar': 'حسنًا', 'en': 'Done'},
    'adhkar_evening_say': {'ar': 'وفي المساء تقول', 'en': 'In the evening, say'},
    'adhkar_tap_hint': {'ar': 'اضغط على الذكر أو العدّاد', 'en': 'Tap the text or the counter'},

    // المصحف
    'mushaf_continue': {'ar': 'تابع من حيث توقفت', 'en': 'Continue where you stopped'},
    'mushaf_ayahs': {'ar': 'آياتها', 'en': 'Ayahs:'},
    'mushaf_surah_title': {'ar': 'سورة {name}', 'en': 'Surah {name}'},
    'mushaf_smaller': {'ar': 'تصغير الخط', 'en': 'Smaller text'},
    'mushaf_bigger': {'ar': 'تكبير الخط', 'en': 'Larger text'},
    'mushaf_page': {'ar': 'صفحة', 'en': 'Page'},
    'mushaf_juz': {'ar': 'الجزء', 'en': 'Juz'},
    'mushaf_mode_pages': {'ar': 'تقليب الصفحات أفقيًا', 'en': 'Turn pages sideways'},
    'mushaf_mode_scroll': {'ar': 'تقليب الصفحات عموديًا', 'en': 'Scroll pages down'},
    'mushaf_error': {
      'ar': 'ملف المصحف به مشكلة، راسلنا لإصلاحه',
      'en': 'The Mushaf file has a problem. Please report it so we can fix it'
    },
    'mushaf_source': {
      'ar': 'نص المصحف من مشروع تنزيل (tanzil.net) بالرسم العثماني، دون أي تعديل',
      'en': 'Quran text from the Tanzil Project (tanzil.net), Uthmani script, unmodified'
    },

    // الإعدادات
    'theme': {'ar': 'المظهر', 'en': 'Appearance'},
    'theme_system': {'ar': 'مثل إعدادات الهاتف', 'en': 'Follow system'},
    'theme_light': {'ar': 'فاتح', 'en': 'Light'},
    'theme_dark': {'ar': 'داكن', 'en': 'Dark'},
    'privacy_policy': {'ar': 'سياسة الخصوصية', 'en': 'Privacy policy'},
    'privacy_policy_sub': {
      'ar': 'ما يحفظه التطبيق على هاتفك وما يُرسَل منه',
      'en': 'What the app keeps on your phone and what it sends'
    },
  };
}
