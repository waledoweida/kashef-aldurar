import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'content/content_remote.dart';
import 'firebase_config.dart';
import 'l10n/strings.dart';
import 'screens/home_screen.dart';
import 'services/analytics.dart';
import 'services/audio.dart';
import 'services/crash_reporter.dart';
import 'services/native.dart';
import 'services/remote_settings.dart';
import 'services/update_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CrashReporter.install();
  if (!kIsWeb) await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final firebaseReady = await _initFirebase();
  final prefs = await SharedPreferences.getInstance();
  final state = AppState.create(prefs, firebaseReady: firebaseReady);
  ContentRemote.load(prefs);

  // الصوت في الخلفية لازم يتجهّز قبل runApp عشان audio_service يربط نفسه بالـ Activity
  if (!kIsWeb) await KashefAudio.init();

  runApp(KashefApp(state: state));

  // كل اللي بعد كده محتاج نت أو مش مستعجل، فمايأخرش فتح التطبيق
  unawaited(state.prayer.syncNative());
  if (firebaseReady) {
    _setupPush();
    unawaited(_afterStart(state));
  }
}

/// لو بيانات Firebase مش متسجلة (firebase_config.dart فاضي)، التطبيق بيشتغل كامل
/// من غير لوحة تحكم؛ ده مقصود عشان النت والسيرفر يبقوا «زيادة» مش شرط.
Future<bool> _initFirebase() async {
  if (firebaseApiKey.isEmpty) return false;
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: firebaseApiKey,
        appId: firebaseAppId,
        messagingSenderId: firebaseSenderId,
        projectId: firebaseProjectId,
      ),
    );
  } catch (_) {
    return false;
  }
  // App Check: بيثبت لـ Firestore إن الطلب جاي من التطبيق الحقيقي اللي من جوجل بلاي،
  // عشان محدش يزوّر عدّاد السبحة أو الإحصائيات من برّه.
  if (!kIsWeb) {
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kReleaseMode ? const AndroidPlayIntegrityProvider() : const AndroidDebugProvider(),
      );
    } catch (_) {}
  }
  return true;
}

Future<void> _afterStart(AppState state) async {
  state.remote = await RemoteSettings.refresh(state.prefs, firebaseReady: true);
  await ContentRemote.sync(state.prefs, state.remote.contentVersions);
  String version = '';
  try {
    final info = await PackageInfo.fromPlatform();
    version = '${info.version}+${info.buildNumber}';
  } catch (_) {}
  await Analytics.flush(installId: state.settings.installId, version: version, firebaseReady: true);
  await state.tasbeeh.flush();
}

/// إشعارات لوحة التحكم بتتبعت لموضوع all. لو التطبيق مقفول Firebase بيعرضها لوحده؛
/// لو مفتوح، بنعرضها إحنا من كود أندرويد عشان المستخدم مايفوّتهاش.
void _setupPush() {
  try {
    FirebaseMessaging.instance.subscribeToTopic('all').catchError((_) {});
    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n != null) KashefNative.showNotification(n.title ?? S.t('app_name'), n.body ?? '');
      Analytics.count('act', 'push_received');
    });
    FirebaseMessaging.onMessageOpenedApp.listen((_) => Analytics.count('act', 'push_opened'));
  } catch (_) {}
}

class KashefApp extends StatefulWidget {
  final AppState state;
  const KashefApp({super.key, required this.state});

  @override
  State<KashefApp> createState() => _KashefAppState();
}

class _KashefAppState extends State<KashefApp> {
  final _navKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    if (widget.state.firebaseReady) {
      // رسالة التحديث بعد ما الرئيسية تظهر وإعدادات لوحة التحكم توصل، ومرة واحدة بس
      Future.delayed(const Duration(seconds: 4), () {
        final ctx = _navKey.currentContext;
        if (ctx != null && ctx.mounted) UpdateService.maybeShow(ctx, widget.state.remote, widget.state.prefs);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.state.settings;
    return AppScope(
      state: widget.state,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          navigatorKey: _navKey,
          title: S.t('app_name'),
          debugShowCheckedModeBanner: false,
          locale: Locale(settings.lang),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: settings.themeMode,
          // خط الموبايل الكبير جدًا بيقصّ الكلام في الكروت، فبنحدّه من غير ما نلغيه
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2)),
              child: child!,
            );
          },
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
