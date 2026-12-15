import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/prayer/prayer_settings.dart';
import 'package:kashef_aldurar/salawat/salawat_screen.dart' show salawatEtaText;
import 'package:kashef_aldurar/salawat/salawat_store.dart';
import 'package:kashef_aldurar/tasbeeh/tasbeeh_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SalawatStore store;
  var now = DateTime(2026, 12, 13, 10);

  setUp(() async {
    now = DateTime(2026, 12, 13, 10);
    SharedPreferences.setMockInitialValues({});
    store = SalawatStore(await SharedPreferences.getInstance(), clock: () => now);
  });

  Future<void> taps(int n) async {
    for (var i = 0; i < n; i++) {
      await store.tap();
    }
  }

  test('الكاملة منقولة بالحرف من حصن المسلم، والقصيرة الصيغة اللي اختارها صاحب التطبيق', () {
    final hisn = jsonDecode(File('assets/data/hisn.json').readAsStringSync()) as Map;
    final items = {
      for (final s in hisn['sections'] as List)
        for (final i in (s as Map)['items'] as List) '${(i as Map)['id']}': '${i['text']}'
    };
    final ibrahimi = salawatForms.firstWhere((f) => f.id == 'ibrahimi').text;
    expect(ibrahimi, items['23.1']);
    expect(salawatForms.first.text, 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ');
    // نفس الصيغة في ذكر السبحة
    expect(tasbeehList.firstWhere((d) => d.id == 'salat').ar, salawatForms.first.text);
  });

  test('الضغط بيزوّد الإجمالي وعدّ النهارده، والباقي للمليون بيقل', () async {
    await taps(7);
    expect(store.total, 7);
    expect(store.today, 7);
    expect(store.remaining, salawatGoal - 7);
    expect(store.thisMonth, 7);
  });

  test('المحطات بتطلع مرة واحدة لما العدّ يعدّيها، والمليون التاني محطة برضه', () {
    expect(SalawatStore.milestoneBetween(998, 999), isNull);
    expect(SalawatStore.milestoneBetween(999, 1000), 1000);
    expect(SalawatStore.milestoneBetween(1000, 1001), isNull);
    expect(SalawatStore.milestoneBetween(9999, 10000), 10000);
    expect(SalawatStore.milestoneBetween(999999, 1000000), 1000000);
    expect(SalawatStore.milestoneBetween(1000999, 1001000), 1001000);
    expect(SalawatStore.milestoneBetween(1999999, 2000000), 2000000);
  });

  test('بعد المليون التحدّي بيكمّل في مليون جديد', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sw_total', salawatGoal - 1);
    expect(await store.tap(), salawatGoal);
    expect(store.millions, 1);
    expect(store.inCurrent, 0);
    expect(store.remaining, salawatGoal);
  });

  test('امبارح والشهر ده والشهر اللي فات بالتقويم', () async {
    now = DateTime(2026, 11, 30, 22);
    await taps(4); // الشهر اللي فات
    now = DateTime(2026, 12, 1, 9);
    await taps(2);
    now = DateTime(2026, 12, 2, 9);
    await taps(3);
    expect(store.today, 3);
    expect(store.yesterday, 2);
    expect(store.thisMonth, 5);
    expect(store.lastMonth, 4);
    expect(store.total, 9);
    expect(store.lastDays(7), 9);
    expect(store.daily(3), [4, 2, 3]);
  });

  test('الأيام المتتالية وأيام الهدف وأحسن يوم', () async {
    await store.setDailyTarget(3);
    now = DateTime(2026, 12, 10, 9);
    await taps(3);
    now = DateTime(2026, 12, 11, 9);
    await taps(5);
    now = DateTime(2026, 12, 12, 9);
    await taps(1);
    now = DateTime(2026, 12, 13, 9);
    // النهارده لسه فاضي: العدّ من امبارح
    expect(store.streak, 3);
    expect(store.goalStreak, 0);
    await taps(3);
    expect(store.streak, 4);
    expect(store.goalStreak, 1);
    expect(store.bestDay, 5);
  });

  test('المدة المتوقعة للمليون بمعدّل آخر 30 يوم', () async {
    expect(store.daysToGoal(), isNull);
    await taps(30); // 30 في 30 يوم = صلاة في اليوم
    expect(store.daysToGoal(), salawatGoal - 30);
  });

  test('السجل مابيحتفظش بأكتر من سنتين', () async {
    now = DateTime(2024, 1, 1);
    await taps(2);
    now = DateTime(2026, 12, 13);
    await taps(1);
    final hist = jsonDecode((await SharedPreferences.getInstance()).getString('sw_hist')!) as Map;
    expect(hist.keys, ['2026-12-13']);
    expect(store.total, 3);
  });

  test('الإعدادات بتتحفظ', () async {
    expect(store.sound, isTrue);
    expect(store.vibrate, isTrue);
    expect(store.dailyTarget, 100);
    await store.setSound(false);
    await store.setVibrate(false);
    await store.setDailyTarget(500);
    await store.setForm('ibrahimi');
    final again = SalawatStore(await SharedPreferences.getInstance());
    expect(again.sound, isFalse);
    expect(again.vibrate, isFalse);
    expect(again.dailyTarget, 500);
    expect(again.form.id, 'ibrahimi');
  });

  test('التذكير بيبعت وقت كل يوم لمنبّه أندرويد', () async {
    final calls = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), null));

    final prayer = PrayerSettings(await SharedPreferences.getInstance());
    await prayer.setSalawatAt(20 * 60 + 30);
    var args = calls.last.arguments as Map;
    expect(args['adhkarSalawat'], isFalse);
    expect((args['days'] as List).first.containsKey('salawat'), isFalse);

    await prayer.setSalawatReminder(true);
    args = calls.last.arguments as Map;
    expect(args['adhkarSalawat'], isTrue);
    expect((args['adhkarTitles'] as Map)['salawat'], isNotEmpty);
    final days = (args['days'] as List).cast<Map>();
    expect(days, hasLength(30));
    for (var i = 0; i < 7; i++) {
      final at = DateTime.fromMillisecondsSinceEpoch(days[i]['salawat'] as int);
      expect((at.hour, at.minute), (20, 30));
    }
    final first = DateTime.fromMillisecondsSinceEpoch(days[0]['salawat'] as int);
    final second = DateTime.fromMillisecondsSinceEpoch(days[1]['salawat'] as int);
    expect(second.difference(first).inHours, inInclusiveRange(23, 25));
  });

  test('ميعاد المليون: شهر وسنة، ولو بعيد قوي كام في اليوم يخلّصه في سنة', () async {
    expect(salawatEtaText(store, now), isNull);
    // 11 صلاة في 30 يوم (زي صورة المستخدم): الميعاد آلاف السنين، فبنقول المطلوب في اليوم
    await taps(11);
    expect(salawatEtaText(store, now), 'لتُكمل المليون خلال عام واحد تحتاج إلى 2,740 صلاة يوميًا');
    // 1,000 في اليوم لمدة 30 يوم: باقي 969,989 بمعدّل 1,000 يبقى 970 يوم تقريبًا
    await store.prefs.setInt('sw_total', 30011);
    final hist = {for (var i = 0; i < 30; i++) _day(now.subtract(Duration(days: i))): 1000};
    await store.prefs.setString('sw_hist', jsonEncode(hist));
    final fresh = SalawatStore(store.prefs, clock: () => now);
    expect(salawatEtaText(fresh, now), 'بمعدّلك في آخر 30 يومًا ستُكمل المليون في أغسطس 2029 تقريبًا');
  });
}

String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
