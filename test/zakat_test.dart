import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/calculator/zakat.dart';
import 'package:kashef_aldurar/services/remote_settings.dart';

void main() {
  group('النصاب', () {
    test('على الدهب: 85 جرام × سعر الجرام', () {
      final r = calculateZakat(const ZakatInput(cash: 1, goldPrice: 4000));
      expect(r.nisab, 340000);
    });

    test('على الفضة: 595 جرام × سعر الجرام', () {
      final r = calculateZakat(const ZakatInput(cash: 1, silverPrice: 50, basis: NisabBasis.silver));
      expect(r.nisab, 29750);
    });

    test('بالظبط على النصاب: عليه زكاة', () {
      final r = calculateZakat(const ZakatInput(cash: 340000, goldPrice: 4000));
      expect(r.reachesNisab, isTrue);
      expect(r.zakat, 8500);
    });

    test('أقل من النصاب بجنيه: مفيش زكاة', () {
      final r = calculateZakat(const ZakatInput(cash: 339999, goldPrice: 4000));
      expect(r.reachesNisab, isFalse);
      expect(r.zakat, 0);
    });

    test('نفس المبلغ ممكن يوصل نصاب الفضة ومايوصلش نصاب الدهب', () {
      const cash = 100000.0;
      final gold = calculateZakat(const ZakatInput(cash: cash, goldPrice: 4000, silverPrice: 50));
      final silver =
          calculateZakat(const ZakatInput(cash: cash, goldPrice: 4000, silverPrice: 50, basis: NisabBasis.silver));
      expect(gold.zakat, 0);
      expect(silver.zakat, 2500);
    });
  });

  group('المال كله بيتجمع', () {
    test('نقود + دهب + فضة + تجارة، والزكاة 2.5% من المجموع', () {
      final r = calculateZakat(const ZakatInput(
        cash: 200000,
        goldGrams: 50,
        goldKarat: 24,
        silverGrams: 1000,
        tradeGoods: 100000,
        goldPrice: 4000,
        silverPrice: 50,
      ));
      expect(r.goldValue, 200000);
      expect(r.silverValue, 50000);
      expect(r.total, 550000);
      expect(r.zakat, 13750);
    });

    test('دهب عيار 21 بيتحسب بالدهب الخالص اللي فيه', () {
      expect(pureGold(24, 21), 21);
      expect(pureGold(100, 18), 75);
      final r = calculateZakat(const ZakatInput(goldGrams: 100, goldKarat: 21, goldPrice: 4000));
      // 100 جرام عيار 21 = 87.5 جرام خالص = 350000، فوق نصاب 85 جرام
      expect(r.goldValue, 350000);
      expect(r.zakat, 8750);
    });

    test('دهب عيار 21 أقل من النصاب الخالص: 95 جرام = 83.1 خالص', () {
      final r = calculateZakat(const ZakatInput(goldGrams: 95, goldKarat: 21, goldPrice: 4000));
      expect(r.reachesNisab, isFalse);
    });

    test('مفيش مال خالص: صفر من غير مشكلة', () {
      final r = calculateZakat(const ZakatInput(goldPrice: 4000));
      expect(r.ok, isTrue);
      expect(r.total, 0);
      expect(r.zakat, 0);
    });
  });

  group('المدخلات الناقصة أو الغلط', () {
    test('من غير سعر اللي بنقيس عليه النصاب', () {
      expect(calculateZakat(const ZakatInput(cash: 1000)).problem, ZakatProblem.missingBasisPrice);
      expect(
        calculateZakat(const ZakatInput(cash: 1000, goldPrice: 4000, basis: NisabBasis.silver)).problem,
        ZakatProblem.missingBasisPrice,
      );
    });

    test('فيه فضة من غير سعر الفضة', () {
      final r = calculateZakat(const ZakatInput(silverGrams: 700, goldPrice: 4000));
      expect(r.problem, ZakatProblem.missingMetalPrice);
    });

    test('أرقام سالبة أو مش أرقام', () {
      expect(calculateZakat(const ZakatInput(cash: -5, goldPrice: 4000)).problem, ZakatProblem.invalid);
      expect(calculateZakat(const ZakatInput(cash: double.nan, goldPrice: 4000)).problem, ZakatProblem.invalid);
      expect(calculateZakat(const ZakatInput(cash: double.infinity, goldPrice: 4000)).problem, ZakatProblem.invalid);
    });
  });

  test('السعر الاسترشادي من لوحة التحكم: رقم موجب بس', () {
    expect(RemoteSettings.fromMap({'goldPrice': 4100.5}).goldPrice, 4100.5);
    expect(RemoteSettings.fromMap({'silverPrice': '52'}).silverPrice, 52);
    expect(RemoteSettings.fromMap({'goldPrice': -1}).goldPrice, 0);
    expect(RemoteSettings.fromMap({'goldPrice': 'abc'}).goldPrice, 0);
    expect(RemoteSettings.fromMap({}).goldPrice, 0);
    final back = RemoteSettings.fromMap(const RemoteSettings(goldPrice: 4000, silverPrice: 50).toMap());
    expect((back.goldPrice, back.silverPrice), (4000, 50));
  });
}
