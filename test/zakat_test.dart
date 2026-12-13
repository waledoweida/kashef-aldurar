import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/calculator/metal_prices.dart';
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
        gold: [GoldHolding(24, 50)],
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
      final r = calculateZakat(const ZakatInput(gold: [GoldHolding(21, 100)], goldPrice: 4000));
      // 100 جرام عيار 21 = 87.5 جرام خالص = 350000، فوق نصاب 85 جرام
      expect(r.goldValue, 350000);
      expect(r.zakat, 8750);
    });

    test('دهب عيار 21 أقل من النصاب الخالص: 95 جرام = 83.1 خالص', () {
      final r = calculateZakat(const ZakatInput(gold: [GoldHolding(21, 95)], goldPrice: 4000));
      expect(r.reachesNisab, isFalse);
    });

    test('كذا عيار مع بعض: كل عيار بوزنه وسعره', () {
      // 10 جرام 24 + 40 جرام 21 + 20 جرام 18، وسعر 24 = 4000
      final r = calculateZakat(const ZakatInput(
        gold: [GoldHolding(24, 10), GoldHolding(21, 40), GoldHolding(18, 20)],
        goldPrice: 4000,
      ));
      expect(r.goldValue, 40000 + 140000 + 60000);
      expect(r.pureGoldGrams, 10 + 35 + 15);
      // 60 جرام خالص أقل من نصاب 85
      expect(r.reachesNisab, isFalse);
    });

    test('سعر عيار مكتوب بيغلب على المحسوب من 24', () {
      const i = ZakatInput(gold: [GoldHolding(21, 100)], goldPrice: 4000, karatPrices: {21: 3600});
      expect(i.priceFor(21), 3600);
      expect(i.priceFor(18), 3000);
      expect(calculateZakat(i).goldValue, 360000);
    });

    test('سعر عيار من غير سعر 24 والنصاب على الفضة: بيحسب عادي', () {
      final r = calculateZakat(const ZakatInput(
        gold: [GoldHolding(21, 100)],
        karatPrices: {21: 3500},
        silverPrice: 50,
        basis: NisabBasis.silver,
      ));
      expect(r.ok, isTrue);
      expect(r.goldValue, 350000);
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

    test('دهب من عيار مالوش سعر ولا سعر 24', () {
      final r =
          calculateZakat(const ZakatInput(gold: [GoldHolding(18, 10)], silverPrice: 50, basis: NisabBasis.silver));
      expect(r.problem, ZakatProblem.missingMetalPrice);
    });

    test('وزن أو سعر عيار سالب', () {
      expect(
          calculateZakat(const ZakatInput(gold: [GoldHolding(21, -1)], goldPrice: 4000)).problem, ZakatProblem.invalid);
      expect(calculateZakat(const ZakatInput(goldPrice: 4000, karatPrices: {21: -3})).problem, ZakatProblem.invalid);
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

  group('أسعار السوق', () {
    test('سعر الأونصة بيتحول لسعر الجرام', () {
      const body = '{"date":"2026-12-13","xau":{"egp":124413.9,"usd":2600}}';
      final o = MetalPriceService.parseOunce(body, 'xau', 'egp')!;
      expect(o.date, '2026-12-13');
      expect((o.ounce / troyOunceGrams).round(), 4000);
    });

    test('ملف مش مفهوم أو عملة مش موجودة: null', () {
      expect(MetalPriceService.parseOunce('<html>', 'xau', 'egp'), isNull);
      expect(MetalPriceService.parseOunce('{"xau":{"usd":1}}', 'xau', 'egp'), isNull);
      expect(MetalPriceService.parseOunce('{"xau":{"egp":-1}}', 'xau', 'egp'), isNull);
      expect(MetalPriceService.parseOunce('{"xau":{"egp":"x"}}', 'xau', 'egp'), isNull);
    });

    test('العملة من بلد الموبايل', () {
      expect(currencyForCountry('SA'), 'sar');
      expect(currencyForCountry('eg'), 'egp');
      expect(currencyForCountry(null), 'egp');
      expect(currencyForCountry('ZZ'), 'egp');
      for (final c in ['egp', 'sar', 'usd', 'eur', 'try']) {
        expect(zakatCurrencies.containsKey(c), isTrue);
      }
    });
  });
}
