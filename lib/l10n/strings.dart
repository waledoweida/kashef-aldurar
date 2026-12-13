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

  /// «7 آيات» و«286 آية» و«1 ayah» و«7 ayahs»: العدد من 3 لـ 10 بياخد الجمع في العربي
  static String ayahCount(int n) {
    final plural = isAr ? (n >= 3 && n <= 10) : n != 1;
    return '$n ${t(plural ? 'quran_ayah_few' : 'quran_ayah_one')}';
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
    'lang_ar': {'ar': 'العربي', 'en': 'Arabic'},
    'lang_en': {'ar': 'الإنجليزي', 'en': 'English'},
    'coming_soon': {
      'ar': 'الميزة دي بنجهّزها وهتنزل قريب إن شاء الله',
      'en': 'This feature is being prepared and will arrive soon'
    },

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
    'f_quran': {'ar': 'القرآن الكريم', 'en': 'The Holy Quran'},
    'f_quran_sub': {'ar': 'اقرا واسمع 114 سورة', 'en': 'Read and listen, 114 surahs'},
    'f_morning': {'ar': 'أذكار الصباح', 'en': 'Morning Adhkar'},
    'f_morning_sub': {'ar': 'أذكار أول اليوم', 'en': 'Start-of-day remembrance'},
    'f_evening': {'ar': 'أذكار المساء', 'en': 'Evening Adhkar'},
    'f_evening_sub': {'ar': 'أذكار آخر اليوم', 'en': 'End-of-day remembrance'},
    'f_hisn': {'ar': 'حصن المسلم', 'en': 'Fortress of the Muslim'},
    'f_hisn_sub': {'ar': 'أدعية لكل موقف', 'en': 'Supplications for every moment'},
    'f_nawawi': {'ar': 'الأربعون النووية', 'en': 'Forty Hadith of Nawawi'},
    'f_nawawi_sub': {'ar': '42 حديث', 'en': '42 hadiths'},
    'f_calculator': {'ar': 'الحاسبة الشرعية', 'en': 'Islamic Calculator'},
    'f_calculator_sub': {'ar': 'الزكاة والمواريث', 'en': 'Zakat and inheritance'},
    'f_tasbeeh': {'ar': 'السبحة', 'en': 'Tasbeeh'},
    'f_tasbeeh_sub': {'ar': 'أذكارك وعدّها وإحصائياتها', 'en': 'Your dhikr, counts and stats'},
    'f_qibla': {'ar': 'القبلة', 'en': 'Qibla'},
    'f_qibla_sub': {'ar': 'بوصلة لاتجاه الكعبة', 'en': 'Compass to the Kaaba'},
    'f_radio': {'ar': 'إذاعة القرآن الكريم', 'en': 'Quran Radio'},
    'f_radio_sub': {'ar': 'بث مباشر', 'en': 'Live stream'},

    // السبحة
    'tasbeeh_tap': {'ar': 'اضغط للتسبيح', 'en': 'Tap to glorify'},
    'tasbeeh_reset': {'ar': 'تصفير الدورة', 'en': 'Reset this round'},
    'tasbeeh_add': {'ar': 'ذكر جديد', 'en': 'New dhikr'},
    'tasbeeh_add_title': {'ar': 'أضف ذكرك', 'en': 'Add your dhikr'},
    'tasbeeh_add_hint': {'ar': 'اكتب الذكر زي ما بتقوله', 'en': 'Write the dhikr as you say it'},
    'tasbeeh_edit': {'ar': 'تعديل الذكر', 'en': 'Edit dhikr'},
    'tasbeeh_delete': {'ar': 'مسح الذكر', 'en': 'Delete dhikr'},
    'tasbeeh_delete_q': {
      'ar': 'الذكر ده هيتمسح ومعاه كل عدّه وإحصائياته. متأكد؟',
      'en': 'This dhikr and all its counts and stats will be deleted. Are you sure?'
    },
    'tasbeeh_save': {'ar': 'حفظ', 'en': 'Save'},
    'tasbeeh_cancel': {'ar': 'إلغاء', 'en': 'Cancel'},
    'tasbeeh_empty_text': {'ar': 'اكتب الذكر الأول', 'en': 'Write the dhikr first'},
    'tasbeeh_dup': {'ar': 'الذكر ده موجود قبل كده', 'en': 'This dhikr is already there'},
    'tasbeeh_stats': {'ar': 'إحصائياتي', 'en': 'My stats'},
    'tasbeeh_all_dhikr': {'ar': 'كل الأذكار', 'en': 'All adhkar'},
    'tasbeeh_yesterday': {'ar': 'امبارح', 'en': 'Yesterday'},
    'tasbeeh_week': {'ar': 'آخر 7 أيام', 'en': 'Last 7 days'},
    'tasbeeh_month': {'ar': 'آخر 30 يوم', 'en': 'Last 30 days'},
    'tasbeeh_year': {'ar': 'آخر سنة', 'en': 'Last year'},
    'tasbeeh_total': {'ar': 'من الأول', 'en': 'All time'},
    'tasbeeh_streak': {'ar': 'أيام ورا بعض', 'en': 'Day streak'},
    'tasbeeh_best': {'ar': 'أحسن يوم', 'en': 'Best day'},
    'tasbeeh_daily': {'ar': 'عدّك يوم بيوم', 'en': 'Day by day'},
    'tasbeeh_7': {'ar': 'أسبوع', 'en': 'Week'},
    'tasbeeh_30': {'ar': 'شهر', 'en': 'Month'},
    'tasbeeh_top': {'ar': 'أكتر أذكارك', 'en': 'Your top adhkar'},
    'tasbeeh_none': {'ar': 'لسه مفيش عدّ في الفترة دي', 'en': 'No counts in this period yet'},
    'tasbeeh_private': {'ar': 'عدّك محفوظ على موبايلك بس ومش بيتبعت لحد', 'en': 'Your counts stay on your phone only'},
    'f_salawat': {'ar': 'مليونية الصلاة على النبي ﷺ', 'en': 'A Million Salawat'},
    'f_salawat_sub': {'ar': 'تحدّيك لمليون صلاة على النبي', 'en': 'Your challenge to a million salawat'},
    'salawat_tap': {'ar': 'اضغط للصلاة على النبي', 'en': 'Tap to send salawat'},
    'salawat_road': {'ar': 'طريقك للمليون', 'en': 'Your road to a million'},
    'salawat_remaining': {'ar': 'فاضل', 'en': 'Left:'},
    'salawat_millions_done': {'ar': 'مليون ×', 'en': 'Million ×'},
    'salawat_eta': {'ar': 'بمعدّلك في آخر 30 يوم هتكمّل المليون بعد {n} يوم', 'en': 'At your last 30 days pace you finish in {n} days'},
    'salawat_goal_of': {'ar': 'هدفك النهارده', 'en': 'Today\'s goal'},
    'salawat_goal_done': {'ar': 'كمّلت هدفك النهارده، ربنا يتقبّل', 'en': 'You reached today\'s goal, may Allah accept it'},
    'salawat_milestone_body': {'ar': 'صلاة على النبي ﷺ لحد دلوقتي، ربنا يتقبّل منك', 'en': 'salawat so far, may Allah accept them'},
    'salawat_continue': {'ar': 'كمّل', 'en': 'Continue'},
    'salawat_this_month': {'ar': 'الشهر ده', 'en': 'This month'},
    'salawat_last_month': {'ar': 'الشهر اللي فات', 'en': 'Last month'},
    'salawat_periods': {'ar': 'عدّك في كل فترة', 'en': 'Your count by period'},
    'salawat_goal_streak': {'ar': 'أيام كمّلت الهدف', 'en': 'Goal streak'},
    'salawat_milestones': {'ar': 'محطات الطريق', 'en': 'Milestones'},
    'salawat_virtue': {'ar': 'فضل الصلاة على النبي ﷺ', 'en': 'Virtue of salawat'},
    'salawat_settings': {'ar': 'الإعدادات', 'en': 'Settings'},
    'salawat_form': {'ar': 'الصيغة اللي على الزرار', 'en': 'Wording on the button'},
    'salawat_daily_goal': {'ar': 'هدفك اليومي', 'en': 'Daily goal'},
    'salawat_sound': {'ar': 'صوت مع كل ضغطة', 'en': 'Sound on each tap'},
    'salawat_vibrate': {'ar': 'اهتزاز مع كل ضغطة', 'en': 'Vibrate on each tap'},
    'salawat_remind_sub': {'ar': 'تذكير مرة كل يوم في الوقت اللي تختاره', 'en': 'Once a day at a time you choose'},
    'salawat_remind_at': {'ar': 'كل يوم الساعة', 'en': 'Every day at'},
    'salawat_change_time': {'ar': 'غيّر الوقت', 'en': 'Change time'},
    'salawat_remind_title': {'ar': 'صلِّ على النبي ﷺ وكمّل وردك النهارده', 'en': 'Send salawat on the Prophet ﷺ today'},
    'tasbeeh_widget': {'ar': 'تسبيحك النهارده', 'en': 'Your tasbeeh today'},

    // القبلة
    'qibla_facing': {'ar': 'إنت في اتجاه القبلة', 'en': 'You are facing the Qibla'},
    'qibla_turn_right': {'ar': 'لف يمين', 'en': 'Turn right'},
    'qibla_turn_left': {'ar': 'لف شمال', 'en': 'Turn left'},
    'qibla_waiting': {'ar': 'البوصلة بتشتغل…', 'en': 'Starting the compass…'},
    'qibla_no_sensor': {
      'ar': 'موبايلك مفيهوش حساس بوصلة، فالدايرة ثابتة والشمال فوق. القبلة ناحية {dir}',
      'en': 'Your phone has no compass sensor, so the dial is fixed with north up. The Qibla is to the {dir}'
    },
    'qibla_calibrate': {
      'ar': 'البوصلة محتاجة ضبط: حرّك الموبايل في الهوا على شكل رقم 8 كذا مرة',
      'en': 'The compass needs calibrating: move your phone in a figure 8 a few times'
    },
    'qibla_tip': {
      'ar': 'امسك الموبايل زي ما تحب، نايم على كفّك أو واقف قدامك، وبعيد عن الحديد والمغناطيس وجراب المغناطيس',
      'en': 'Hold your phone flat or upright in front of you, away from metal, magnets and magnetic cases'
    },
    'qibla_bearing': {'ar': 'اتجاه القبلة', 'en': 'Qibla direction'},
    'qibla_your_heading': {'ar': 'اتجاه موبايلك', 'en': 'Your heading'},
    'qibla_from_north': {'ar': 'من الشمال', 'en': 'from north'},
    'qibla_distance': {'ar': 'المسافة للكعبة', 'en': 'Distance to the Kaaba'},
    'qibla_km': {'ar': 'كيلومتر', 'en': 'kilometres'},
    'qibla_place': {'ar': 'مكانك', 'en': 'Your location'},
    'qibla_update': {'ar': 'حدّد مكاني', 'en': 'Locate me'},
    'qibla_located': {'ar': 'اتحدّد مكانك واتظبطت القبلة عليه', 'en': 'Location updated and the Qibla adjusted'},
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
    'radio_loading': {'ar': 'بيوصل للإذاعة…', 'en': 'Connecting…'},
    'radio_brand': {'ar': 'إذاعة\nالقرآن الكريم', 'en': 'إذاعة\nالقرآن الكريم'},
    'radio_tap_to_listen': {'ar': 'دوس تشغيل وتسمع البث على طول', 'en': 'Tap play to listen live'},
    'radio_background_hint': {
      'ar': 'شغالة. تقدر تقفل الشاشة أو تخرج من التطبيق وهتكمّل، والتحكم من الإشعار',
      'en': 'Playing. You can lock the screen or leave the app and it keeps going. Control it from the notification'
    },
    'radio_listening': {'ar': 'بتسمع من', 'en': 'Listening for'},
    'radio_sleep': {'ar': 'إيقاف تلقائي بعد', 'en': 'Stop automatically after'},
    'radio_sleep_left': {'ar': 'هتقف بعد', 'en': 'Stops in'},
    'radio_sleep_cancel': {'ar': 'إلغاء', 'en': 'Cancel'},
    'radio_sleep_15': {'ar': '15 دقيقة', 'en': '15 min'},
    'radio_sleep_30': {'ar': '30 دقيقة', 'en': '30 min'},
    'radio_sleep_60': {'ar': 'ساعة', 'en': '1 hour'},
    'radio_not_set': {'ar': 'رابط الإذاعة لسه ما اتحطش', 'en': 'Radio link is not set yet'},
    'f_prayer': {'ar': 'مواقيت الصلاة', 'en': 'Prayer Times'},
    'f_prayer_sub': {'ar': 'الأذان والعدّ التنازلي', 'en': 'Adhan and countdown'},
    'tasbeeh_today': {'ar': 'النهارده', 'en': 'Today'},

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
      'ar': 'بنجيب سعر السوق أوتوماتيك بالعملة اللي تختارها، وتقدر تعدّله لسعر محل الصاغة',
      'en': 'We fetch the market price in the currency you pick, and you can change it to your jeweller\'s price'
    },
    'zakat_gold_title': {'ar': 'الدهب', 'en': 'Gold'},
    'zakat_gold_intro': {
      'ar': 'لو عندك أكتر من عيار، أضف كل عيار ووزنه',
      'en': 'If you own more than one karat, add each karat and its weight'
    },
    'zakat_grams': {'ar': 'الوزن بالجرام', 'en': 'Weight (grams)'},
    'zakat_add_karat': {'ar': 'أضف عيار تاني', 'en': 'Add another karat'},
    'zakat_remove_karat': {'ar': 'شيل العيار ده', 'en': 'Remove this karat'},
    'zakat_karat_price': {'ar': 'سعر جرام عيار', 'en': 'Price of 1g of karat'},
    'zakat_karat_derived': {
      'ar': 'لو سبتها فاضية بنحسبها من سعر عيار 24',
      'en': 'Leave it empty to work it out from the 24k price'
    },
    'zakat_currency': {'ar': 'العملة', 'en': 'Currency'},
    'zakat_prices_loading': {'ar': 'بنجيب أسعار النهارده…', 'en': 'Getting today\'s prices…'},
    'zakat_prices_auto': {'ar': 'سعر السوق العالمي', 'en': 'World market price'},
    'zakat_prices_manual': {'ar': 'انت كاتب الأسعار بنفسك', 'en': 'You entered the prices yourself'},
    'zakat_prices_failed': {
      'ar': 'ماقدرناش نجيب الأسعار دلوقتي، اكتبها بنفسك',
      'en': 'Couldn\'t get prices right now. Enter them yourself'
    },
    'zakat_prices_refresh': {'ar': 'سعر السوق', 'en': 'Market price'},
    'zakat_gold_value': {'ar': 'قيمة الدهب', 'en': 'Gold value'},
    'zakat_pure_grams': {'ar': 'جرام خالص', 'en': 'g pure'},
    'zakat_gold_price': {'ar': 'سعر جرام الدهب عيار 24', 'en': 'Price of 1g of 24k gold'},
    'zakat_silver_price': {'ar': 'سعر جرام الفضة', 'en': 'Price of 1g of silver'},
    'zakat_suggested': {'ar': 'سعر استرشادي:', 'en': 'Guide price:'},
    'zakat_basis': {'ar': 'النصاب على', 'en': 'Nisab based on'},
    'zakat_basis_gold': {'ar': 'الدهب (85 جرام)', 'en': 'Gold (85g)'},
    'zakat_basis_silver': {'ar': 'الفضة (595 جرام)', 'en': 'Silver (595g)'},
    'zakat_calc': {'ar': 'احسب', 'en': 'Calculate'},
    'zakat_reset': {'ar': 'امسح', 'en': 'Clear'},
    'zakat_due': {'ar': 'الزكاة المستحقة (2.5%)', 'en': 'Zakat due (2.5%)'},
    'zakat_not_due': {
      'ar': 'مالك لسه ماوصلش النصاب، فمفيش زكاة',
      'en': 'Your wealth is below the nisab, so no zakat is due'
    },
    'zakat_total': {'ar': 'مجموع مالك', 'en': 'Your total'},
    'zakat_nisab': {'ar': 'النصاب', 'en': 'Nisab'},
    'zakat_need_gold_price': {
      'ar': 'اكتب سعر جرام الدهب عشان نعرف النصاب',
      'en': 'Enter the gold price to work out the nisab'
    },
    'zakat_need_silver_price': {
      'ar': 'اكتب سعر جرام الفضة عشان نعرف النصاب',
      'en': 'Enter the silver price to work out the nisab'
    },
    'zakat_need_metal_price': {
      'ar': 'كتبت دهب أو فضة من غير سعرهم، اكتب السعر عشان نحسب قيمتهم',
      'en': 'You entered gold or silver without its price. Enter the price to value it'
    },
    'zakat_invalid': {
      'ar': 'فيه رقم مش مظبوط، اتأكد من الخانات',
      'en': 'One of the numbers isn\'t valid. Check the fields'
    },
    'zakat_notes': {
      'ar':
          'الزكاة بتجب لما المال يوصل النصاب ويعدّي عليه سنة هجرية كاملة. الحاسبة للاسترشاد، ولو عندك ديون أو أسهم أو حالة خاصة اسأل أهل العلم.',
      'en':
          'Zakat is due when wealth reaches the nisab and a full lunar year passes on it. This is a guide; for debts, shares or special cases, ask a scholar.'
    },
    'inheritance_title': {'ar': 'حاسبة المواريث', 'en': 'Inheritance calculator'},
    'inheritance_sub': {'ar': 'الفروض والتعصيب والعول والرد', 'en': 'Shares, residue, awl and radd'},
    'inh_disclaimer': {
      'ar':
          'الحاسبة للاسترشاد وبتغطي الورثة المشهورين بس. قبل ما تقسم تركة فعلًا اعرض المسألة على مختص في المواريث، خصوصًا لو فيه وصية أو دين أو ذوي أرحام.',
      'en':
          'This is a guide and covers the common heirs only. Before dividing a real estate, show the case to an inheritance specialist, especially if there is a will, a debt or distant relatives.'
    },
    'inh_estate': {'ar': 'التركة (اختياري)', 'en': 'Estate (optional)'},
    'inh_estate_hint': {
      'ar': 'بعد تجهيز الميت وسداد ديونه وتنفيذ وصيته في حدود التلت',
      'en': 'After funeral costs, debts, and any will up to one third'
    },
    'inh_group_spouse': {'ar': 'الزوج أو الزوجة', 'en': 'Spouse'},
    'inh_group_parents': {'ar': 'الأب والأم والأجداد', 'en': 'Parents and grandparents'},
    'inh_group_children': {'ar': 'الأولاد وأولاد الابن', 'en': 'Children and son\'s children'},
    'inh_group_siblings': {'ar': 'الإخوة والأخوات', 'en': 'Brothers and sisters'},
    'inh_more': {'ar': 'زوّد', 'en': 'Add'},
    'inh_less': {'ar': 'قلّل', 'en': 'Remove'},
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
      'ar': 'الفروض زادت عن التركة، فاتقسمت بالنسبة (عَوْل).',
      'en': 'The shares added up to more than the estate, so they were reduced in proportion (awl).'
    },
    'inh_note_radd': {
      'ar': 'فضل باقي ومفيش عاصب، فرجع لأصحاب الفروض غير الزوجين (رَدّ).',
      'en': 'A remainder was left with no residuary heir, so it went back to the sharers other than the spouse (radd).'
    },
    'inh_note_unassigned': {
      'ar': 'فاضل جزء مالوش وارث من اللي في الحاسبة، بيروح لذوي الأرحام أو بيت المال',
      'en': 'Part of the estate has no heir in this calculator. It goes to distant relatives or the public treasury'
    },
    'inh_no_share': {'ar': 'ورثة ماخدوش حاجة', 'en': 'Heirs who get nothing'},
    'inh_block_bySon': {'ar': 'محجوب بالابن', 'en': 'Excluded by the son'},
    'inh_block_byMaleDescendant': {'ar': 'محجوب بالابن أو ابن الابن', 'en': 'Excluded by a son or son\'s son'},
    'inh_block_byFather': {'ar': 'محجوب بالأب', 'en': 'Excluded by the father'},
    'inh_block_byGrandfather': {'ar': 'محجوب بالجد', 'en': 'Excluded by the grandfather'},
    'inh_block_byMother': {'ar': 'محجوبة بالأم', 'en': 'Excluded by the mother'},
    'inh_block_byDescendant': {'ar': 'محجوب بالفرع الوارث', 'en': 'Excluded by a descendant heir'},
    'inh_block_byFullBrother': {'ar': 'محجوب بالأخ الشقيق', 'en': 'Excluded by the full brother'},
    'inh_block_bySistersTwoThirds': {
      'ar': 'الأخوات الشقيقات استكملوا التلتين',
      'en': 'The full sisters already took two thirds'
    },
    'inh_block_byDaughtersTwoThirds': {'ar': 'البنات استكملوا التلتين', 'en': 'The daughters already took two thirds'},
    'inh_block_bySisterWithDaughters': {
      'ar': 'محجوب بالأخت الشقيقة لأنها عصبة مع البنات',
      'en': 'Excluded by the full sister, who takes the residue with the daughters'
    },
    'inh_block_noResidue': {
      'ar': 'عاصب ومافضلش باقي، أو فيه عاصب أقرب منه',
      'en': 'A residuary heir with nothing left, or a closer residuary heir exists'
    },
    'inh_problem_none': {'ar': 'اختار الورثة الأول', 'en': 'Choose the heirs first'},
    'inh_problem_invalid': {
      'ar': 'الاختيار مش مظبوط: مينفعش زوج وزوجة مع بعض',
      'en': 'This choice isn\'t valid: a husband and a wife can\'t both inherit'
    },
    'inh_problem_grandfatherWithSiblings': {
      'ar': 'الجد مع الإخوة مسألة فيها خلاف مشهور بين العلماء، فمابنحسبهاش. اسأل مختص.',
      'en':
          'A grandfather with brothers and sisters is a case scholars differ on, so we don\'t calculate it. Ask a specialist.'
    },
    'inh_problem_musharraka': {
      'ar': 'دي المسألة المشرّكة، وفيها خلاف مشهور بين العلماء، فمابنحسبهاش. اسأل مختص.',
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
    'next_prayer': {'ar': 'الصلاة الجاية', 'en': 'Next prayer'},
    'adhan_title': {'ar': 'حان الآن موعد أذان', 'en': 'It is time for'},
    'adhan_alerts': {'ar': 'تنبيه الأذان', 'en': 'Adhan alerts'},
    'adhan_alerts_sub': {
      'ar': 'تنبيه في وقت كل صلاة حتى والتطبيق مقفول',
      'en': 'An alert at each prayer, even when the app is closed'
    },
    'adhan_voice': {'ar': 'صوت الأذان', 'en': 'Adhan voice'},
    'adhan_stop': {'ar': 'إيقاف الأذان', 'en': 'Stop adhan'},
    'voice_system': {'ar': 'صوت الإشعارات العادي', 'en': 'Default notification sound'},
    'voice_system_sub': {'ar': 'نغمة الإشعارات اللي على الموبايل', 'en': "Your phone's notification tone"},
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
    'voice_listen': {'ar': 'اسمع الصوت', 'en': 'Listen'},
    'voice_stop': {'ar': 'إيقاف', 'en': 'Stop'},
    'voice_note': {
      'ar': 'الأذان بيشتغل بصوت الإشعارات، فبيحترم وضع الصامت. وتقدر توقفه من زرار «إيقاف الأذان» في الإشعار.',
      'en':
          'The adhan plays as a notification, so silent mode mutes it. Tap "Stop adhan" on the notification to stop it.',
    },
    'voice_none': {
      'ar': 'أصوات المؤذنين بتتضاف وقت بناء النسخة، والنسخة دي مفيهاش أصوات، فالأذان بصوت الإشعارات العادي.',
      'en': 'Muezzin voices are added when the app is built. This build has none, so the adhan uses the default sound.',
    },
    'voice_credits': {'ar': 'مصادر التسجيلات وتراخيصها', 'en': 'Recording sources and licences'},
    'voice_credits_sub': {
      'ar': 'كل التسجيلات من Wikimedia Commons بتراخيص حرة. اسم الملف، وصاحبه، والترخيص:',
      'en': 'All recordings are from Wikimedia Commons under free licences. File, author and licence:',
    },
    'pinned_bar': {'ar': 'إشعار ثابت بالمواقيت', 'en': 'Pinned prayer bar'},
    'pinned_bar_sub': {
      'ar': 'الصلاة الجاية دايمًا قدامك في الإشعارات',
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
    'loc_detect': {'ar': 'حدد مكاني', 'en': 'Locate me'},
    'loc_pick': {'ar': 'اختار مدينة', 'en': 'Pick a city'},
    'loc_current': {'ar': 'مكاني الحالي', 'en': 'My location'},
    'loc_gps_off': {
      'ar': 'شغّل الـ GPS في الموبايل وجرّب تاني، أو اختار مدينتك',
      'en': 'Turn on GPS and try again, or pick your city'
    },
    'loc_denied': {
      'ar': 'إذن المكان مقفول. اختار مدينتك من القائمة',
      'en': 'Location permission is off. Pick your city from the list'
    },
    'loc_failed': {
      'ar': 'معرفناش نحدد مكانك، اختار مدينتك من القائمة',
      'en': 'Could not find your location — pick your city'
    },

    // القرآن الكريم (صوت)
    'quran_reciter': {'ar': 'القارئ', 'en': 'Reciter'},
    'quran_tab_read': {'ar': 'المصحف', 'en': 'Mushaf'},
    'quran_tab_listen': {'ar': 'الاستماع', 'en': 'Listen'},
    'quran_pick_reciter': {'ar': 'اختار القارئ', 'en': 'Choose a reciter'},
    'quran_ayah': {'ar': 'الآية', 'en': 'Ayah'},
    'quran_ayah_one': {'ar': 'آية', 'en': 'ayah'},
    'quran_ayah_few': {'ar': 'آيات', 'en': 'ayahs'},
    'quran_bismillah': {'ar': 'البسملة', 'en': 'Basmala'},
    'quran_meccan': {'ar': 'مكية', 'en': 'Meccan'},
    'quran_medinan': {'ar': 'مدنية', 'en': 'Medinan'},
    'quran_download': {'ar': 'حمّل السورة عشان تسمعها من غير نت', 'en': 'Download the surah to listen offline'},
    'quran_downloaded': {'ar': 'متحمّلة على الموبايل', 'en': 'Saved on your phone'},
    'quran_cancel_download': {'ar': 'إلغاء التحميل', 'en': 'Cancel download'},
    'quran_downloads': {'ar': 'التحميلات', 'en': 'Downloads'},
    'quran_downloads_empty': {
      'ar': 'لسه ماحمّلتش أي سورة. اضغط على زرار التحميل جنب السورة عشان تسمعها من غير نت.',
      'en': 'Nothing downloaded yet. Tap the download button next to a surah to listen offline.'
    },
    'quran_used_space': {'ar': 'المساحة المستخدمة', 'en': 'Storage used'},
    'quran_surahs_saved': {'ar': 'سورة متحمّلة', 'en': 'surahs saved'},
    'quran_delete': {'ar': 'امسح', 'en': 'Delete'},
    'quran_delete_reciter': {'ar': 'امسح كل تلاوات القارئ ده', 'en': 'Delete everything for this reciter'},
    'quran_delete_confirm': {
      'ar': 'متأكد إنك عايز تمسح؟ هتحتاج نت عشان تحمّل تاني.',
      'en': 'Delete? You will need internet to download again.'
    },
    'cancel': {'ar': 'لأ', 'en': 'Cancel'},
    'quran_resume': {'ar': 'كمّل من آخر مكان', 'en': 'Continue where you left off'},
    'quran_play': {'ar': 'تشغيل', 'en': 'Play'},
    'quran_pause': {'ar': 'إيقاف مؤقت', 'en': 'Pause'},
    'quran_next': {'ar': 'السورة الجاية', 'en': 'Next surah'},
    'quran_prev': {'ar': 'السورة اللي قبلها', 'en': 'Previous surah'},
    'quran_repeat': {'ar': 'تكرار السورة', 'en': 'Repeat surah'},
    'quran_close': {'ar': 'قفل المشغّل', 'en': 'Close player'},
    'quran_sleep': {'ar': 'مؤقّت النوم', 'en': 'Sleep timer'},
    'quran_sleep_off': {'ar': 'من غير مؤقّت', 'en': 'Off'},
    'quran_minutes': {'ar': 'دقيقة', 'en': 'min'},
    'quran_sleep_left': {'ar': 'هيقف بعد', 'en': 'Stops in'},
    'quran_play_failed': {
      'ar': 'معرفناش نشغّل التلاوة. من غير نت بتشتغل السور المحمّلة بس.',
      'en': 'Could not play the recitation. Offline, only downloaded surahs play.'
    },
    'quran_download_offline': {
      'ar': 'التحميل وقف عشان مفيش نت. اللي اتحمّل محفوظ، وصّل النت وكمّل.',
      'en': 'The download stopped because there is no internet. What finished is saved — reconnect to continue.'
    },
    'audio_unavailable': {
      'ar': 'الصوت مش متاح على الجهاز ده دلوقتي',
      'en': 'Audio is not available on this device right now'
    },
    'quran_sources': {
      'ar': 'التلاوات: EveryAyah.com — فهرس السور: Tanzil.net',
      'en': 'Recitations: EveryAyah.com — Surah index: Tanzil.net'
    },

    // المحتوى الشرعي (الأذكار وحصن المسلم والأربعين والفضائل والدين الإسلامي)
    'content_preparing': {
      'ar': 'المحتوى ده بيتنقل دلوقتي من مصدر موثّق',
      'en': 'This content is being copied from a verified source'
    },
    'content_preparing_sub': {
      'ar': 'بننقل كل نص بالحرف والتشكيل ومعاه مصدره، وهيوصلك في تحديث قريب إن شاء الله',
      'en': 'Every text is copied letter by letter with its source. It will arrive in an update soon'
    },
    'content_left': {'ar': 'الباقي', 'en': 'Remaining'},
    'content_done': {'ar': 'اتقرا', 'en': 'Read'},
    'content_mark_read': {'ar': 'قريته', 'en': 'Mark as read'},
    'content_all_done': {'ar': 'خلصت كل الأذكار، تقبّل الله', 'en': 'All done. May Allah accept'},
    'content_reset': {'ar': 'ابدأ من الأول', 'en': 'Start over'},
    'content_favorite': {'ar': 'المفضّلة', 'en': 'Favorite'},
    'content_favorites': {'ar': 'المفضّلة', 'en': 'Favorites'},
    'content_no_favorites': {
      'ar': 'لسه مافيش حاجة في المفضّلة. اضغط النجمة جنب أي نص عشان يتحفظ هنا',
      'en': 'Nothing here yet. Tap the star next to any text to save it here'
    },
    'content_copy': {'ar': 'نسخ', 'en': 'Copy'},
    'content_copied': {'ar': 'اتنسخ النص ومعاه مصدره', 'en': 'Copied with its source'},
    'content_share': {'ar': 'مشاركة', 'en': 'Share'},
    'content_search': {'ar': 'دوّر من غير تشكيل…', 'en': 'Search…'},
    'content_no_results': {'ar': 'مالقيناش حاجة بالكلمة دي', 'en': 'No results for that word'},
    'content_source': {'ar': 'المصدر:', 'en': 'Source:'},
    'content_memorized': {'ar': 'اتحفظ', 'en': 'Memorized'},
    'content_section_done': {'ar': 'خلصت الباب', 'en': 'I finished this lesson'},
    'content_section_finished': {'ar': 'الباب ده خلص', 'en': 'Lesson finished'},
    'adhkar_remind': {'ar': 'تذكير يومي', 'en': 'Daily reminder'},
    'adhkar_remind_morning': {'ar': 'وقت أذكار الصباح', 'en': 'Time for the morning adhkar'},
    'adhkar_remind_evening': {'ar': 'وقت أذكار المساء', 'en': 'Time for the evening adhkar'},
    'adhkar_remind_on': {'ar': 'هفكّرك كل يوم', 'en': 'You will be reminded daily'},
    'adhkar_remind_off': {'ar': 'التذكير اتقفل', 'en': 'Reminder turned off'},
    'adhkar_remind_morning_sub': {'ar': 'بعد الفجر بنص ساعة', 'en': '30 minutes after Fajr'},
    'adhkar_remind_evening_sub': {'ar': 'بعد العصر بربع ساعة', 'en': '15 minutes after Asr'},
    'content_item_one': {'ar': 'عنصر', 'en': 'item'},
    'content_item_few': {'ar': 'عناصر', 'en': 'items'},
    'adhkar_of': {'ar': 'من', 'en': 'of'},
    'adhkar_finished': {'ar': 'خلصت', 'en': 'Done'},
    'adhkar_prev': {'ar': 'الذكر اللي قبله', 'en': 'Previous'},
    'adhkar_next': {'ar': 'الذكر اللي بعده', 'en': 'Next'},
    'adhkar_font_larger': {'ar': 'كبّر الخط', 'en': 'Larger text'},
    'adhkar_font_smaller': {'ar': 'صغّر الخط', 'en': 'Smaller text'},
    'adhkar_hide_tashkeel': {'ar': 'خبّي التشكيل', 'en': 'Hide diacritics'},
    'adhkar_takhreej': {'ar': 'التخريج', 'en': 'Reference'},
    'adhkar_accept': {'ar': 'تقبّل الله منك', 'en': 'May Allah accept from you'},
    'adhkar_completed': {'ar': 'خلصت', 'en': 'You completed'},
    'adhkar_again': {'ar': 'من الأول', 'en': 'Again'},
    'adhkar_close': {'ar': 'تمام', 'en': 'Done'},
    'adhkar_evening_say': {'ar': 'وفي المساء تقول', 'en': 'In the evening, say'},
    'adhkar_tap_hint': {'ar': 'دوس على الذكر أو العدّاد', 'en': 'Tap the text or the counter'},

    // المصحف
    'mushaf_continue': {'ar': 'كمّل من مكان ما وقفت', 'en': 'Continue where you stopped'},
    'mushaf_ayahs': {'ar': 'آياتها', 'en': 'Ayahs:'},
    'mushaf_surah_title': {'ar': 'سورة {name}', 'en': 'Surah {name}'},
    'mushaf_smaller': {'ar': 'صغّر الخط', 'en': 'Smaller text'},
    'mushaf_bigger': {'ar': 'كبّر الخط', 'en': 'Larger text'},
    'mushaf_page': {'ar': 'صفحة', 'en': 'Page'},
    'mushaf_juz': {'ar': 'الجزء', 'en': 'Juz'},
    'mushaf_mode_pages': {'ar': 'قلّب الصفحات للجنب', 'en': 'Turn pages sideways'},
    'mushaf_mode_scroll': {'ar': 'قلّب الصفحات لتحت', 'en': 'Scroll pages down'},
    'mushaf_error': {
      'ar': 'ملف المصحف فيه مشكلة، ابعتلنا عشان نصلحه',
      'en': 'The Mushaf file has a problem. Please report it so we can fix it'
    },
    'mushaf_source': {
      'ar': 'نص المصحف من مشروع تنزيل (tanzil.net) بالرسم العثماني، من غير أي تعديل',
      'en': 'Quran text from the Tanzil Project (tanzil.net), Uthmani script, unmodified'
    },

    // الإعدادات
    'theme': {'ar': 'الشكل', 'en': 'Appearance'},
    'theme_system': {'ar': 'زي الموبايل', 'en': 'Follow system'},
    'theme_light': {'ar': 'فاتح', 'en': 'Light'},
    'theme_dark': {'ar': 'غامق', 'en': 'Dark'},
  };
}
