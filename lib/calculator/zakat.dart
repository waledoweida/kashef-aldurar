/// حساب زكاة المال: نقود، ودهب، وفضة، وعروض تجارة.
/// القواعد هنا بس، من غير أي واجهة، عشان test/zakat_test.dart يغطيها كلها.
///
/// - النصاب: 85 جرام دهب عيار 24، أو 595 جرام فضة (المستخدم بيختار يقيس على أنهي واحد).
/// - المقدار: ربع العشر (2.5%) من كل المال لو وصل النصاب.
/// - الدهب بعيار أقل بيتحوّل لدهب خالص بالعيار (21 = 21/24 من الجرام).
/// - الحول (سنة هجرية على النصاب) شرط، والحاسبة بتفكّر بيه بس، مابتحسبوش.
library;

const goldNisabGrams = 85.0;
const silverNisabGrams = 595.0;
const zakatRate = 0.025;

/// العيارات المعروفة في السوق
const goldKarats = [24, 22, 21, 18];

enum NisabBasis { gold, silver }

class ZakatInput {
  final double cash;
  final double goldGrams;
  final int goldKarat;
  final double silverGrams;
  final double tradeGoods;

  /// سعر جرام الدهب عيار 24، وجرام الفضة، بنفس عملة المبالغ
  final double goldPrice;
  final double silverPrice;
  final NisabBasis basis;

  const ZakatInput({
    this.cash = 0,
    this.goldGrams = 0,
    this.goldKarat = 24,
    this.silverGrams = 0,
    this.tradeGoods = 0,
    this.goldPrice = 0,
    this.silverPrice = 0,
    this.basis = NisabBasis.gold,
  });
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
  final double silverValue;
  final double total;
  final double nisab;
  final double zakat;
  final ZakatProblem? problem;

  const ZakatResult({
    this.goldValue = 0,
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

ZakatResult calculateZakat(ZakatInput i) {
  final values = [i.cash, i.goldGrams, i.silverGrams, i.tradeGoods, i.goldPrice, i.silverPrice];
  if (values.any(_bad)) return const ZakatResult(problem: ZakatProblem.invalid);

  final basisPrice = i.basis == NisabBasis.gold ? i.goldPrice : i.silverPrice;
  if (basisPrice <= 0) return const ZakatResult(problem: ZakatProblem.missingBasisPrice);
  if ((i.goldGrams > 0 && i.goldPrice <= 0) || (i.silverGrams > 0 && i.silverPrice <= 0)) {
    return const ZakatResult(problem: ZakatProblem.missingMetalPrice);
  }

  final goldValue = pureGold(i.goldGrams, i.goldKarat) * i.goldPrice;
  final silverValue = i.silverGrams * i.silverPrice;
  final total = i.cash + goldValue + silverValue + i.tradeGoods;
  final nisab = (i.basis == NisabBasis.gold ? goldNisabGrams : silverNisabGrams) * basisPrice;
  final zakat = total >= nisab ? total * zakatRate : 0.0;
  return ZakatResult(goldValue: goldValue, silverValue: silverValue, total: total, nisab: nisab, zakat: zakat);
}
