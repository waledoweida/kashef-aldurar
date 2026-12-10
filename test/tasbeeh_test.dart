import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/tasbeeh/tasbeeh_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late TasbeehStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = TasbeehStore(await SharedPreferences.getInstance(), firebaseReady: false);
  });

  test('الضغط بيزوّد الدورة والإجمالي والمعلّق', () async {
    for (var i = 0; i < 5; i++) {
      await store.tap();
    }
    expect(store.round, 5);
    expect(store.lifetime, 5);
    expect(store.today, 5);
    expect(store.pendingTotal, 5);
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

  test('تغيير الذكر بيعدّ لكل ذكر لوحده', () async {
    await store.tap();
    await store.setDhikr('hamd');
    await store.tap();
    await store.tap();
    expect(store.perDhikr('subhan'), 1);
    expect(store.perDhikr('hamd'), 2);
    expect(store.lifetime, 3);
  });

  test('الدفعات ماتعدّيش الحد ومابتضيّعش ولا تسبيحة', () {
    final b = TasbeehStore.batches({'subhan': 4500, 'hamd': 700});
    for (final x in b) {
      expect(x.values.fold<int>(0, (a, c) => a + c), lessThanOrEqualTo(maxBatch));
    }
    int sum(String id) => b.fold<int>(0, (a, x) => a + (x[id] ?? 0));
    expect(sum('subhan'), 4500);
    expect(sum('hamd'), 700);
  });

  test('flush من غير Firebase مابيمسحش المعلّق', () async {
    await store.tap();
    await store.flush();
    expect(store.pendingTotal, 1);
  });
}
