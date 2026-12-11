import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';

/// إعدادات المستخدم المحفوظة على الموبايل. ChangeNotifier عشان تغيير اللغة
/// يعيد بناء التطبيق كله فورًا من غير ما يحتاج يتقفل ويتفتح.
class AppSettings extends ChangeNotifier {
  final SharedPreferences prefs;

  AppSettings(this.prefs) {
    S.lang = lang;
  }

  String get lang => prefs.getString('lang') ?? 'ar';

  Future<void> setLang(String value) async {
    await prefs.setString('lang', value);
    S.lang = value;
    notifyListeners();
  }

  ThemeMode get themeMode => ThemeMode.values[prefs.getInt('theme_mode') ?? ThemeMode.system.index];

  Future<void> setThemeMode(ThemeMode mode) async {
    await prefs.setInt('theme_mode', mode.index);
    notifyListeners();
  }

  /// رقم عشوائي للتثبيت ده بس، عشان الجهاز مايبعتش ملخص نفس اليوم مرتين.
  /// مش مربوط بأي حساب أو رقم جهاز، ولو التطبيق اتمسح بيتغيّر.
  String get installId {
    final saved = prefs.getString('install_id');
    if (saved != null) return saved;
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    final id = List.generate(20, (_) => chars[r.nextInt(chars.length)]).join();
    prefs.setString('install_id', id);
    return id;
  }
}
