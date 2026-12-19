import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// جوجل بلاي بيطلب رابط سياسة الخصوصية جوه التطبيق كمان، مش في صفحة المتجر بس
  /// (التطبيق بيستخدم المكان). الصفحة على موقع صاحب التطبيق (مستودع waledoweida/waledoweida).
  static const privacyUrl = 'https://waledoweida.com/apps/kashef/privacy/';

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final prayer = AppScope.of(context).prayer;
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
          const Divider(),
          ListTile(title: Text(S.t('adhkar_remind'), style: const TextStyle(fontWeight: FontWeight.w700))),
          ListenableBuilder(
            listenable: prayer,
            builder: (context, _) => Column(children: [
              for (final kind in ['morning', 'evening'])
                SwitchListTile(
                  key: ValueKey('settings_adhkar_$kind'),
                  title: Text(S.t('f_$kind')),
                  subtitle: Text(S.t('adhkar_remind_${kind}_sub')),
                  value: prayer.adhkarAlert(kind),
                  onChanged: (v) {
                    prayer.setAdhkarAlert(kind, v);
                    if (v) Analytics.action(kind, 'reminder_on');
                  },
                ),
            ]),
          ),
          const Divider(),
          ListTile(
            key: const ValueKey('settings_privacy'),
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(S.t('privacy_policy')),
            subtitle: Text(S.t('privacy_policy_sub')),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () {
              Analytics.action('settings', 'privacy');
              launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication).catchError((_) => false);
            },
          ),
        ]),
      ),
    );
  }
}
