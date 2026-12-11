import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('settings'))),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(children: [
          ListTile(title: Text(S.t('language'), style: const TextStyle(fontWeight: FontWeight.w700))),
          RadioGroup<String>(
            groupValue: settings.lang,
            onChanged: (v) {
              if (v == null) return;
              settings.setLang(v);
              Analytics.action('settings', 'lang_$v');
            },
            child: Column(children: [
              RadioListTile<String>(value: 'ar', title: Text(S.t('lang_ar'))),
              RadioListTile<String>(value: 'en', title: Text(S.t('lang_en'))),
            ]),
          ),
          const Divider(),
          ListTile(title: Text(S.t('theme'), style: const TextStyle(fontWeight: FontWeight.w700))),
          RadioGroup<ThemeMode>(
            groupValue: settings.themeMode,
            onChanged: (v) {
              if (v != null) settings.setThemeMode(v);
            },
            child: Column(children: [
              RadioListTile<ThemeMode>(value: ThemeMode.system, title: Text(S.t('theme_system'))),
              RadioListTile<ThemeMode>(value: ThemeMode.light, title: Text(S.t('theme_light'))),
              RadioListTile<ThemeMode>(value: ThemeMode.dark, title: Text(S.t('theme_dark'))),
            ]),
          ),
        ]),
      ),
    );
  }
}
