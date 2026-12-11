import 'package:flutter/material.dart';

/// قائمة المميزات في مكان واحد: الرئيسية بتتبني منها، ورقم الميزة (id) هو نفسه
/// اللي بيتسجّل في لوحة التحكم، فاسم العدّاد ما يختلفش عن اسم الميزة أبدًا.
/// test/features_test.dart بيتأكد إن كل ميزة ليها ترجمة بالعربي والإنجليزي.
class Feature {
  final String id;
  final IconData icon;

  /// true للمميزات اللي ماينفعش تشتغل من غير نت أصلًا (البث المباشر)،
  /// عشان الواجهة تعرض رسالة واضحة بدل ما الميزة تقف من غير سبب.
  final bool onlineOnly;

  const Feature(this.id, this.icon, {this.onlineOnly = false});

  String get titleKey => 'f_$id';
  String get subtitleKey => 'f_${id}_sub';
}

/// الترتيب هنا هو ترتيب الكروت في الرئيسية (من اليمين للشمال في العربي)
const features = <Feature>[
  Feature('quran_audio', Icons.menu_book_rounded),
  Feature('prayer', Icons.access_time_filled_rounded),
  Feature('morning', Icons.wb_sunny_rounded),
  Feature('evening', Icons.nightlight_round),
  Feature('hisn', Icons.verified_user_rounded),
  Feature('fadail', Icons.auto_awesome_rounded),
  Feature('nawawi', Icons.import_contacts_rounded),
  Feature('islam', Icons.mosque_rounded),
  Feature('library', Icons.local_library_rounded),
  Feature('calculator', Icons.calculate_rounded),
  Feature('tasbeeh', Icons.touch_app_rounded),
  Feature('radio', Icons.radio_rounded, onlineOnly: true),
];
