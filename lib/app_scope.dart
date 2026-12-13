import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content/content_store.dart';
import 'prayer/prayer_settings.dart';
import 'services/app_settings.dart';
import 'salawat/salawat_store.dart';
import 'services/remote_settings.dart';
import 'tasbeeh/tasbeeh_store.dart';

/// حالة التطبيق كلها في مكان واحد بتوصل لأي شاشة من غير مكتبة إضافية:
/// التطبيق صغير، وInheritedWidget كفاية ومفهوم لأي حد هيقرا الكود بعدين.
class AppState {
  final SharedPreferences prefs;
  final bool firebaseReady;
  final AppSettings settings;
  final PrayerSettings prayer;
  final TasbeehStore tasbeeh;
  final SalawatStore salawat;
  final ContentStore content;
  RemoteSettings remote;

  AppState({
    required this.prefs,
    required this.firebaseReady,
    required this.settings,
    required this.prayer,
    required this.tasbeeh,
    required this.salawat,
    required this.content,
    required this.remote,
  });

  factory AppState.create(SharedPreferences prefs, {required bool firebaseReady}) => AppState(
        prefs: prefs,
        firebaseReady: firebaseReady,
        settings: AppSettings(prefs),
        prayer: PrayerSettings(prefs),
        tasbeeh: TasbeehStore(prefs),
        salawat: SalawatStore(prefs),
        content: ContentStore(prefs),
        remote: RemoteSettings.cached(prefs),
      );
}

class AppScope extends InheritedWidget {
  final AppState state;
  const AppScope({super.key, required this.state, required super.child});

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.state;

  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.state != state;
}
