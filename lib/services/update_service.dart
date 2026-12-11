import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import 'remote_settings.dart';

/// رسالة «فيه نسخة جديدة». اختيارية دايمًا: فيه زرار «بعدين»، وبتقفل باللمس برّه،
/// وبتظهر مرة واحدة بس لكل رقم بناء. التطبيق عمره ما يقف لحد ما المستخدم يحدّث.
class UpdateService {
  static const packageId = 'com.kashefaldurar.kashef_aldurar';
  static const playUrl = 'https://play.google.com/store/apps/details?id=$packageId';

  static bool _shownThisRun = false;

  /// بيتقفل في اختبار المحاكي عشان نسخة الاختبار رقمها صغير والرسالة كانت هتغطي الشاشة
  static bool enabled = true;

  static bool shouldShow({required int latest, required int current, required int? dismissed}) =>
      latest > 0 && current > 0 && latest > current && dismissed != latest;

  static Future<void> maybeShow(BuildContext context, RemoteSettings s, SharedPreferences prefs) async {
    if (!enabled || _shownThisRun) return;
    int current;
    try {
      current = int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0;
    } catch (_) {
      return;
    }
    if (!shouldShow(latest: s.latestBuild, current: current, dismissed: prefs.getInt('update_dismissed'))) return;
    if (!context.mounted) return;
    _shownThisRun = true;
    final msg = (S.isAr ? s.updateMessageAr : s.updateMessageEn).trim();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.system_update_rounded, color: AppColors.gold, size: 40),
        title: Text(S.t('update_title'), textAlign: TextAlign.center),
        content: Text(msg.isEmpty ? S.t('update_default') : msg, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              prefs.setInt('update_dismissed', s.latestBuild);
              Navigator.pop(ctx);
            },
            child: Text(S.t('update_later')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(Uri.parse(playUrl), mode: LaunchMode.externalApplication).catchError((_) => false);
            },
            child: Text(S.t('update_now')),
          ),
        ],
      ),
    );
  }
}
