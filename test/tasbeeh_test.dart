import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/tasbeeh/tasbeeh_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late TasbeehStore store;
  var now = DateTime(2026, 12, 13, 10);

  setUp(() async {
    now = DateTime(2026, 12, 13, 10);
    SharedPreferences.setMockInitialValues({});
    store = TasbeehStore(await SharedPreferences.getInstance(), clock: () => now);
  });

  Future<void> taps(int n) async {
    for (var i = 0; i < n; i++) {
      await store.tap();
    }
  }

  test('الضغط بيزوّد الدورة والإجمالي وعدّ النهارده', () async {
    await taps(5);
    expect(store.round, 5);
    expect(store.lifetime, 5);
    expect(store.today, 5);
    expect(store.perDhikr('subhan'), 5);
  });

  test('الدورة بتخلص عند الهدف وتتصفّر', () async {
    await store.setTarget(33);
    var finished = 0;
    for (var i = 0; i < 66; i++) {
      if (await store.tap()) finished++;
    }
    expect(finished, 2);
    expect(store.round, 0);
    expect(store.rounds, 2);
  });

  test('من غير هدف الدورة مابتخلصش', () async {
    await store.setTarget(0);
    for (var i = 0; i < 150; i++) {
      expect(await store.tap(), isFalse);
    }
    expect(store.round, 150);
  });

  test('كل ذكر ليه عدّه ودورته لوحده، والرجوع لذكر بيكمّل دورته', () async {
    await taps(4);
    await store.setDhikr('hamd');
    await taps(2);
    expect(store.round, 2);
    await store.setDhikr('subhan');
    expect(store.round, 4);
    expect(store.perDhikr('subhan'), 4);
    expect(store.perDhikr('hamd'), 2);
    expect(store.lifetime, 6);
  });

  test('الإحصائيات: النهارده وامبارح وآخر أسبوع وشهر وسنة لكل ذكر لوحده', () async {
    now = DateTime(2026, 1, 1, 9); // من سنة تقريبًا: جوه السنة
    await taps(1);
    now = DateTime(2026, 11, 20, 9); // من 23 يوم: جوه الشهر بس
    await taps(2);
    now = DateTime(2026, 12, 10, 9); // من 3 أيام: جوه الأسبوع
    await store.setDhikr('hamd');
    await taps(3);
    now = DateTime(2026, 12, 12, 23, 59); // امبارح آخر دقيقة
    await taps(4);
    now = DateTime(2026, 12, 13, 0, 1); // النهارده أول دقيقة
    await store.setDhikr('subhan');
    await taps(5);

    expect(store.count(StatsPeriod.today), 5);
    expect(store.count(StatsPeriod.yesterday), 4);
    expect(store.count(StatsPeriod.week), 12);
    expect(store.count(StatsPeriod.month), 14);
    expect(store.count(StatsPeriod.year), 15);
    expect(store.count(StatsPeriod.today, id: 'hamd'), 0);
    expect(store.count(StatsPeriod.yesterday, id: 'hamd'), 4);
    expect(store.count(StatsPeriod.week, id: 'hamd'), 7);
    expect(store.count(StatsPeriod.year, id: 'subhan'), 8);
    expect(store.daily(7), [0, 0, 0, 3, 0, 4, 5]);
    expect(store.streak(), 2);
    expect(store.streak(id: 'hamd'), 1); // امبارح بس، والنهارده لسه مابدأش
    expect(store.bestDay(), 5);
    expect([for (final (d, n) in store.ranking(StatsPeriod.week)) '${d.id}:$n'], ['hamd:7', 'subhan:5']);
    expect(store.ranking(StatsPeriod.today).length, 1);
  });

  test('اللي أقدم من سنتين بيتشال من السجل والإجمالي بيفضل', () async {
    now = DateTime(2023, 1, 1);
    await taps(3);
    now = DateTime(2026, 12, 13);
    await taps(1);
    expect(store.count(StatsPeriod.year), 1);
    expect(store.lifetime, 4);
    expect(store.prefs.getString('tb_hist'), isNot(contains('2023-01-01')));
  });

  test('ذكر المستخدم: يضيفه ويتعدّ لوحده، ومايتكررش، ويتعدّل ويتمسح بعدّه', () async {
    expect(await store.addCustom('   '), isNull);
    expect(await store.addCustom('سُبْحَانَ اللَّهِ'), isNull); // موجود في الافتراضي
    final d = (await store.addCustom('  رَبِّ   اغْفِرْ لِي  '))!;
    expect(d.custom, isTrue);
    expect(d.ar, 'رَبِّ اغْفِرْ لِي');
    expect(store.dhikrId, d.id);
    expect(store.all.last.id, d.id);
    expect(await store.addCustom('رَبِّ اغْفِرْ لِي'), isNull);
    await taps(3);
    expect(store.count(StatsPeriod.today, id: d.id), 3);

    expect(await store.editCustom(d.id, 'الْحَمْدُ لِلَّهِ'), isFalse);
    expect(await store.editCustom(d.id, 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ'), isTrue);
    expect(store.byId(d.id)!.ar, 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ');
    expect(store.perDhikr(d.id), 3);

    await store.setDhikr('hamd');
    await taps(2);
    await store.removeCustom(d.id);
    expect(store.byId(d.id), isNull);
    expect(store.lifetime, 2);
    expect(store.today, 2);
    expect(store.dhikrId, 'hamd');
  });

  test('لو الذكر المختار اتمسح بيرجع للأول، والذكر الطويل بيتقص', () async {
    final d = (await store.addCustom('ذ' * 500))!;
    expect(d.ar.length, maxDhikrLength);
    await store.removeCustom(d.id);
    expect(store.dhikrId, tasbeehList.first.id);
  });

  test('بقايا العدّاد العام القديم بتتشال ومش بتتبعت لحد', () async {
    SharedPreferences.setMockInitialValues({'tb_pending': '{"subhan":5}', 'tb_global': 10, 'tb_life': 7});
    final s = TasbeehStore(await SharedPreferences.getInstance());
    expect(s.prefs.getString('tb_pending'), isNull);
    expect(s.prefs.getInt('tb_global'), isNull);
    expect(s.lifetime, 7);
  });
}
