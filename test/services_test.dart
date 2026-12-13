import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/prayer/location.dart';
import 'package:kashef_aldurar/prayer/prayer_times.dart';
import 'package:kashef_aldurar/services/analytics.dart';
import 'package:kashef_aldurar/services/crash_reporter.dart';
import 'package:kashef_aldurar/services/file_store.dart';
import 'package:kashef_aldurar/services/remote_settings.dart';
import 'package:kashef_aldurar/services/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('الإحصائيات', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('العدّاد بيزيد ومش بيقبل مجموعة غلط', () async {
      await Analytics.feature('tasbeeh');
      await Analytics.feature('tasbeeh');
      await Analytics.count('unknown', 'x');
      final t = await Analytics.today();
      expect(t['feat']['tasbeeh'], 2);
      expect(t.containsKey('unknown'), isFalse);
    });

    test('أسماء العدّادات بتتنضف ومبتطولش', () {
      expect(Analytics.clean('a b/c'), 'a_b_c');
      expect(Analytics.clean('x' * 50).length, 30);
    });

    test('مفتاح العطل فيه النوع ومافيهوش رسالة الخطأ', () {
      final k = CrashReporter.keyFor(StateError('private user text'), null);
      expect(k, 'StateError');
    });
  });

  group('التحديث اختياري', () {
    test('بيظهر بس لو فيه نسخة أحدث ومارفضهاش قبل كده', () {
      expect(UpdateService.shouldShow(latest: 10, current: 9, dismissed: null), isTrue);
      expect(UpdateService.shouldShow(latest: 10, current: 10, dismissed: null), isFalse);
      expect(UpdateService.shouldShow(latest: 10, current: 9, dismissed: 10), isFalse);
      expect(UpdateService.shouldShow(latest: 0, current: 9, dismissed: null), isFalse);
    });

    test('رقم البناء من الرقم الداخلي: arm64 والشاملة الجديدة 2000 + البناء، والشاملة القديمة البناء نفسه', () {
      expect(UpdateService.buildFromVersionCode(2039), 39);
      expect(UpdateService.buildFromVersionCode(2040), 40);
      expect(UpdateService.buildFromVersionCode(39), 39);
      expect(UpdateService.buildFromVersionCode(3000), 1000);
      // نسخة arm64 رقم 39 تشوف إن بناء 40 أحدث منها
      expect(UpdateService.shouldShow(latest: 40, current: UpdateService.buildFromVersionCode(2039), dismissed: null),
          isTrue);
    });

    test('الإعدادات مافيهاش أي حقل تحديث إجباري', () {
      final m = const RemoteSettings().toMap();
      expect(m.keys.any((k) => k.toLowerCase().contains('force')), isFalse);
      final s = RemoteSettings.fromMap({'latestBuild': 5, 'updateForce': true});
      expect(s.toMap().containsKey('updateForce'), isFalse);
    });
  });

  group('الإذاعة', () {
    test('فيه إذاعة افتراضية لو لوحة التحكم مابعتتش حاجة', () {
      expect(RemoteSettings.fromMap({}).stations, isNotEmpty);
    });

    test('روابط مش https بتترفض', () {
      final s = RemoteSettings.fromMap({
        'stations': [
          {'id': 'a', 'ar': 'أ', 'url': 'http://x'},
          {'id': 'b', 'ar': 'ب', 'url': 'https://y'},
        ]
      });
      expect(s.stations.map((e) => e.id), ['b']);
    });
  });

  group('الملفات', () {
    test('الرابط بيتبني من GitHub Pages ومابيقبلش ..', () {
      expect(FileStore.urlFor('audio/1.mp3').toString(), '${FileStore.baseUrl}audio/1.mp3');
      expect(() => FileStore.urlFor('../x'), throwsArgumentError);
      expect(FileStore.localName('a/b c.mp3'), 'a_b_c.mp3');
    });
  });

  group('المواقيت', () {
    test('ترتيب المواقيت في القاهرة صح ومعقول', () {
      final t = calculatePrayerTimes(
        date: DateTime(2026, 6, 21),
        lat: 30.0444,
        lng: 31.2357,
        method: methodById('egypt'),
      );
      final order = Prayer.values.map((p) => t[p]).toList();
      for (var i = 1; i < order.length; i++) {
        expect(order[i].isAfter(order[i - 1]), isTrue, reason: '${Prayer.values[i]}');
      }
      // الضهر في القاهرة حوالي 9:55 بتوقيت جرينتش؛ بنقارن بـ UTC عشان الاختبار مايعتمدش على منطقة جهاز الـ CI
      final d = t[Prayer.dhuhr].toUtc();
      expect(d.hour * 60 + d.minute, inInclusiveRange(9 * 60 + 40, 10 * 60 + 10));
    });

    test('بعد العشاء الصلاة الجاية فجر بكرة', () {
      final m = methodById('egypt');
      final d = DateTime(2026, 1, 10);
      final today = calculatePrayerTimes(date: d, lat: 30, lng: 31, method: m);
      final tomorrow = calculatePrayerTimes(date: d.add(const Duration(days: 1)), lat: 30, lng: 31, method: m);
      final n = nextPrayerFrom(today, tomorrow, DateTime(2026, 1, 10, 23, 30));
      expect(n.prayer, Prayer.fajr);
      expect(n.time.day, 11);
    });

    test('أقرب مدينة وطريقة الحساب حسب الدولة', () {
      final (c, km) = nearestCity(30.05, 31.24);
      expect(c.name, 'القاهرة');
      expect(km, lessThan(10));
      expect(methodForCountry('SA'), 'makkah');
      expect(methodForCountry('eg'), 'egypt');
      expect(methodForCountry(null), isNull);
    });
  });
}
