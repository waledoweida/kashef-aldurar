/// حساب زكاة المال: نقود، ودهب (من كذا عيار)، وفضة، وعروض تجارة.
/// القواعد هنا بس، من غير أي واجهة، عشان test/zakat_test.dart يغطيها كلها.
///
/// - النصاب: 85 جرام دهب عيار 24، أو 595 جرام فضة (المستخدم بيختار يقيس على أنهي واحد).
/// - المقدار: ربع العشر (2.5%) من كل المال لو وصل النصاب.
/// - الدهب ممكن يبقى من كذا عيار، ولكل عيار وزنه. قيمة كل عيار = وزنه × سعر جرامه.
///   لو سعر العيار مش مكتوب بيتحسب من عيار 24 بنسبة الدهب الخالص (21 = 21/24).
/// - الحول (سنة هجرية على النصاب) شرط، والحاسبة بتفكّر بيه بس، مابتحسبوش.
library;

const goldNisabGrams = 85.0;
const silverNisabGrams = 595.0;
const zakatRate = 0.025;

/// العيارات المعروفة في السوق
const goldKarats = [24, 22, 21, 18];

enum NisabBasis { gold, silver }

/// دهب من عيار واحد ووزنه بالجرام
class GoldHolding {
  final int karat;
  final double grams;
  const GoldHolding(this.karat, this.grams);
}

class ZakatInput {
  final double cash;
  final List<GoldHolding> gold;
  final double silverGrams;
  final double tradeGoods;

  /// سعر جرام الدهب عيار 24، وجرام الفضة، بنفس عملة المبالغ
  final double goldPrice;
  final double silverPrice;

  /// سعر جرام عيار معيّن لو المستخدم كتبه (مثلًا 21 ← سعره في محل الصاغة).
  /// العيار اللي مش هنا سعره بيتحسب من عيار 24.
  final Map<int, double> karatPrices;
  final NisabBasis basis;

  const ZakatInput({
    this.cash = 0,
    this.gold = const [],
    this.silverGrams = 0,
    this.tradeGoods = 0,
    this.goldPrice = 0,
    this.silverPrice = 0,
    this.karatPrices = const {},
    this.basis = NisabBasis.gold,
  });

  /// سعر جرام العيار ده: المكتوب له لو موجود، وإلا محسوب من عيار 24
  double priceFor(int karat) {
    final own = karatPrices[karat] ?? 0;
    return own > 0 ? own : derivedKaratPrice(goldPrice, karat);
  }
}

enum ZakatProblem {
  /// سعر الدهب أو الفضة اللي بنقيس عليه النصاب مش مكتوب
  missingBasisPrice,

  /// فيه دهب أو فضة من غير سعرهم، فمش عارفين نحسب قيمتهم
  missingMetalPrice,

  /// رقم سالب أو مش رقم
  invalid,
}

class ZakatResult {
  final double goldValue;
  final double pureGoldGrams;
  final double silverValue;
  final double total;
  final double nisab;
  final double zakat;
  final ZakatProblem? problem;

  const ZakatResult({
    this.goldValue = 0,
    this.pureGoldGrams = 0,
    this.silverValue = 0,
    this.total = 0,
    this.nisab = 0,
    this.zakat = 0,
    this.problem,
  });

  bool get ok => problem == null;
  bool get reachesNisab => ok && nisab > 0 && total >= nisab;
}

bool _bad(double v) => !v.isFinite || v < 0;

/// الجرامات الخالصة من دهب بعيار معيّن
double pureGold(double grams, int karat) => grams * karat.clamp(1, 24) / 24;

/// سعر جرام عيار معيّن محسوب من سعر جرام عيار 24
double derivedKaratPrice(double price24, int karat) => price24 * karat.clamp(1, 24) / 24;

ZakatResult calculateZakat(ZakatInput i) {
  final values = [
    i.cash,
    i.silverGrams,
    i.tradeGoods,
    i.goldPrice,
    i.silverPrice,
    for (final g in i.gold) g.grams,
    ...i.karatPrices.values,
  ];
  if (values.any(_bad)) return const ZakatResult(problem: ZakatProblem.invalid);

  final basisPrice = i.basis == NisabBasis.gold ? i.goldPrice : i.silverPrice;
  if (basisPrice <= 0) return const ZakatResult(problem: ZakatProblem.missingBasisPrice);
  final goldWithoutPrice = i.gold.any((g) => g.grams > 0 && i.priceFor(g.karat) <= 0);
  if (goldWithoutPrice || (i.silverGrams > 0 && i.silverPrice <= 0)) {
    return const ZakatResult(problem: ZakatProblem.missingMetalPrice);
  }

  var goldValue = 0.0, pure = 0.0;
  for (final g in i.gold) {
    goldValue += g.grams * i.priceFor(g.karat);
    pure += pureGold(g.grams, g.karat);
  }
  final silverValue = i.silverGrams * i.silverPrice;
  final total = i.cash + goldValue + silverValue + i.tradeGoods;
  final nisab = (i.basis == NisabBasis.gold ? goldNisabGrams : silverNisabGrams) * basisPrice;
  final zakat = total >= nisab ? total * zakatRate : 0.0;
  return ZakatResult(
    goldValue: goldValue,
    pureGoldGrams: pure,
    silverValue: silverValue,
    total: total,
    nisab: nisab,
    zakat: zakat,
  );
}
