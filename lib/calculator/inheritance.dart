/// حساب المواريث للورثة الأساسيين بالفروض والتعصيب والعول والرد.
/// القواعد هنا بس، من غير واجهة، وعليها test/inheritance_test.dart.
///
/// المسائل اللي فيها خلاف مشهور بين المذاهب (الجد مع الإخوة، والمشرّكة) مابنحسبهاش:
/// بنقول للمستخدم إنها محتاجة مختص، بدل ما نختار مذهب من عندنا.
library;

/// كسر بسيط، عشان الأنصبة تفضل مضبوطة من غير تقريب
class Frac implements Comparable<Frac> {
  final int n;
  final int d;
  const Frac._(this.n, this.d);

  factory Frac(int n, [int d = 1]) {
    if (d == 0) throw ArgumentError('denominator 0');
    if (d < 0) {
      n = -n;
      d = -d;
    }
    final g = _gcd(n.abs(), d);
    return Frac._(n ~/ (g == 0 ? 1 : g), d ~/ (g == 0 ? 1 : g));
  }

  static const zero = Frac._(0, 1);
  static const one = Frac._(1, 1);

  static int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

  Frac operator +(Frac o) => Frac(n * o.d + o.n * d, d * o.d);
  Frac operator -(Frac o) => Frac(n * o.d - o.n * d, d * o.d);
  Frac operator *(Frac o) => Frac(n * o.n, d * o.d);
  Frac operator /(Frac o) => Frac(n * o.d, d * o.n);
  Frac times(int k) => Frac(n * k, d);
  Frac div(int k) => Frac(n, d * k);

  bool get isZero => n == 0;
  double get value => n / d;

  @override
  int compareTo(Frac o) => (n * o.d).compareTo(o.n * d);
  bool operator >(Frac o) => compareTo(o) > 0;
  bool operator <(Frac o) => compareTo(o) < 0;

  @override
  bool operator ==(Object other) => other is Frac && other.n == n && other.d == d;
  @override
  int get hashCode => Object.hash(n, d);
  @override
  String toString() => d == 1 ? '$n' : '$n/$d';
}

enum Heir {
  husband,
  wife,
  father,
  mother,
  grandfather,
  maternalGrandmother,
  paternalGrandmother,
  son,
  daughter,
  sonsSon,
  sonsDaughter,
  fullBrother,
  fullSister,
  paternalBrother,
  paternalSister,
  maternalSibling,
}

/// عدد كل وارث. الزوج والأب والأم والجد والجدتين واحد بالكتير، والزوجات لحد 4.
class Heirs {
  final Map<Heir, int> counts;
  const Heirs(this.counts);
  int operator [](Heir h) => counts[h] ?? 0;
  bool has(Heir h) => this[h] > 0;

  static const maxCount = {
    Heir.husband: 1,
    Heir.wife: 4,
    Heir.father: 1,
    Heir.mother: 1,
    Heir.grandfather: 1,
    Heir.maternalGrandmother: 1,
    Heir.paternalGrandmother: 1,
  };
}

enum InheritanceProblem {
  /// مفيش ورثة
  none,

  /// زوج وزوجة مع بعض، أو أعداد غلط
  invalid,

  /// الجد مع الإخوة الأشقاء أو لأب: فيها خلاف مشهور
  grandfatherWithSiblings,

  /// المسألة المشرّكة: فيها خلاف مشهور
  musharraka,
}

/// ليه وارث ماخدش حاجة
enum BlockReason {
  bySon,
  byMaleDescendant,
  byFather,
  byGrandfather,
  byMother,
  byDescendant,
  byFullBrother,
  bySistersTwoThirds,
  byDaughtersTwoThirds,
  bySisterWithDaughters,
  noResidue,
}

class HeirShare {
  final Heir heir;
  final int count;

  /// نصيب المجموعة كلها من التركة
  final Frac share;

  /// فرض، أو تعصيب، أو الاتنين (الأب مع البنات)
  final bool fixed;
  final bool residuary;
  const HeirShare(this.heir, this.count, this.share, {this.fixed = false, this.residuary = false});

  Frac get perPerson => share.div(count);
}

class InheritanceResult {
  final List<HeirShare> shares;
  final Map<Heir, BlockReason> blocked;

  /// المجموع زاد عن التركة فاتقسم بالنسبة (العول)
  final bool awl;

  /// الباقي رجع لأصحاب الفروض (الرد)
  final bool radd;

  /// باقي مالوش وارث من اللي في الحاسبة (بيروح لذوي الأرحام أو بيت المال)
  final Frac unassigned;
  final InheritanceProblem? problem;

  const InheritanceResult({
    this.shares = const [],
    this.blocked = const {},
    this.awl = false,
    this.radd = false,
    this.unassigned = Frac.zero,
    this.problem,
  });

  bool get ok => problem == null;
  HeirShare? of(Heir h) {
    for (final s in shares) {
      if (s.heir == h) return s;
    }
    return null;
  }
}

InheritanceResult calculateInheritance(Heirs h) {
  // التحقق من المدخلات
  for (final e in h.counts.entries) {
    final max = Heirs.maxCount[e.key];
    if (e.value < 0 || (max != null && e.value > max))
      return const InheritanceResult(problem: InheritanceProblem.invalid);
  }
  if (h.has(Heir.husband) && h.has(Heir.wife)) return const InheritanceResult(problem: InheritanceProblem.invalid);
  if (h.counts.values.every((v) => v == 0)) return const InheritanceResult(problem: InheritanceProblem.none);

  final blocked = <Heir, BlockReason>{};
  int c(Heir x) => blocked.containsKey(x) ? 0 : h[x];
  void block(Heir x, BlockReason r) {
    if (h.has(x)) blocked[x] = r;
  }

  // الحجب
  if (h.has(Heir.father)) block(Heir.grandfather, BlockReason.byFather);
  if (h.has(Heir.mother)) {
    block(Heir.maternalGrandmother, BlockReason.byMother);
    block(Heir.paternalGrandmother, BlockReason.byMother);
  }
  if (h.has(Heir.son)) {
    block(Heir.sonsSon, BlockReason.bySon);
    block(Heir.sonsDaughter, BlockReason.bySon);
  }
  if (c(Heir.sonsDaughter) > 0 && h[Heir.daughter] >= 2 && c(Heir.sonsSon) == 0) {
    block(Heir.sonsDaughter, BlockReason.byDaughtersTwoThirds);
  }
  final maleDescendant = h.has(Heir.son) || c(Heir.sonsSon) > 0;
  final femaleDescendant = h.has(Heir.daughter) || c(Heir.sonsDaughter) > 0;
  final descendant = maleDescendant || femaleDescendant;
  final maleAscendant = h.has(Heir.father) || c(Heir.grandfather) > 0;

  for (final s in [Heir.fullBrother, Heir.fullSister, Heir.paternalBrother, Heir.paternalSister]) {
    if (maleDescendant) {
      block(s, BlockReason.byMaleDescendant);
    } else if (h.has(Heir.father)) {
      block(s, BlockReason.byFather);
    }
  }
  if (descendant) {
    block(Heir.maternalSibling, BlockReason.byDescendant);
  } else if (maleAscendant) {
    block(Heir.maternalSibling, h.has(Heir.father) ? BlockReason.byFather : BlockReason.byGrandfather);
  }

  // الجد مع الإخوة الأشقاء أو لأب: مسألة خلافية، مابنحسبهاش
  if (c(Heir.grandfather) > 0 &&
      [Heir.fullBrother, Heir.fullSister, Heir.paternalBrother, Heir.paternalSister].any((x) => c(x) > 0)) {
    return InheritanceResult(blocked: blocked, problem: InheritanceProblem.grandfatherWithSiblings);
  }

  // الأخت الشقيقة مع البنات بتبقى عصبة، وبتحجب الإخوة لأب زي الأخ الشقيق
  final fullSisterWithDaughters = c(Heir.fullSister) > 0 && c(Heir.fullBrother) == 0 && femaleDescendant;
  if (c(Heir.fullBrother) > 0) {
    block(Heir.paternalBrother, BlockReason.byFullBrother);
    block(Heir.paternalSister, BlockReason.byFullBrother);
  } else if (fullSisterWithDaughters) {
    block(Heir.paternalBrother, BlockReason.bySisterWithDaughters);
    block(Heir.paternalSister, BlockReason.bySisterWithDaughters);
  } else if (c(Heir.fullSister) >= 2 && c(Heir.paternalBrother) == 0) {
    block(Heir.paternalSister, BlockReason.bySistersTwoThirds);
  }

  // المشرّكة: زوج، وأم أو جدة، واتنين أو أكتر إخوة لأم، وإخوة أشقاء ذكور
  final hasMotherOrGrandmother =
      h.has(Heir.mother) || c(Heir.maternalGrandmother) > 0 || c(Heir.paternalGrandmother) > 0;
  if (h.has(Heir.husband) &&
      hasMotherOrGrandmother &&
      c(Heir.maternalSibling) >= 2 &&
      c(Heir.fullBrother) > 0 &&
      !descendant &&
      !maleAscendant) {
    return InheritanceResult(blocked: blocked, problem: InheritanceProblem.musharraka);
  }

  final fixed = <Heir, Frac>{};
  final siblingsAll = h[Heir.fullBrother] +
      h[Heir.fullSister] +
      h[Heir.paternalBrother] +
      h[Heir.paternalSister] +
      h[Heir.maternalSibling];

  // الأزواج
  if (h.has(Heir.husband)) fixed[Heir.husband] = descendant ? Frac(1, 4) : Frac(1, 2);
  if (h.has(Heir.wife)) fixed[Heir.wife] = descendant ? Frac(1, 8) : Frac(1, 4);

  // الأب والجد: السدس مع الفرع الوارث، وتعصيب لو مفيش ولد ذكر
  final ascendant = h.has(Heir.father) ? Heir.father : (c(Heir.grandfather) > 0 ? Heir.grandfather : null);
  if (ascendant != null && descendant) fixed[ascendant] = Frac(1, 6);

  // الأم: السدس مع الفرع الوارث أو اتنين إخوة أو أكتر (حتى لو محجوبين)، والتلت غير كده.
  // العُمَريّتان: زوج أو زوجة مع أب وأم بس → الأم تاخد تلت الباقي بعد الزوج.
  if (h.has(Heir.mother)) {
    if (descendant || siblingsAll >= 2) {
      fixed[Heir.mother] = Frac(1, 6);
    } else if (h.has(Heir.father) && (h.has(Heir.husband) || h.has(Heir.wife))) {
      fixed[Heir.mother] = (Frac.one - fixed[h.has(Heir.husband) ? Heir.husband : Heir.wife]!).div(3);
    } else {
      fixed[Heir.mother] = Frac(1, 3);
    }
  }

  // الجدات: السدس، بيتقسم لو اتنين
  final grandmothers = [Heir.maternalGrandmother, Heir.paternalGrandmother].where((x) => c(x) > 0).toList();
  for (final g in grandmothers) {
    fixed[g] = Frac(1, 6).div(grandmothers.length);
  }

  // البنات
  if (h.has(Heir.daughter) && !h.has(Heir.son)) {
    fixed[Heir.daughter] = h[Heir.daughter] == 1 ? Frac(1, 2) : Frac(2, 3);
  }
  // بنات الابن (لو مفيش ابن ابن يعصّبهم)
  if (c(Heir.sonsDaughter) > 0 && c(Heir.sonsSon) == 0) {
    if (!h.has(Heir.daughter)) {
      fixed[Heir.sonsDaughter] = h[Heir.sonsDaughter] == 1 ? Frac(1, 2) : Frac(2, 3);
    } else if (h[Heir.daughter] == 1) {
      fixed[Heir.sonsDaughter] = Frac(1, 6); // تكملة الثلثين
    }
  }
  // الأخوات الشقيقات (لو مفيش أخ شقيق ولا فرع وارث)
  if (c(Heir.fullSister) > 0 && c(Heir.fullBrother) == 0 && !femaleDescendant) {
    fixed[Heir.fullSister] = h[Heir.fullSister] == 1 ? Frac(1, 2) : Frac(2, 3);
  }
  // الأخوات لأب
  if (c(Heir.paternalSister) > 0 && c(Heir.paternalBrother) == 0 && !femaleDescendant) {
    if (c(Heir.fullSister) == 0) {
      fixed[Heir.paternalSister] = h[Heir.paternalSister] == 1 ? Frac(1, 2) : Frac(2, 3);
    } else if (c(Heir.fullSister) == 1) {
      fixed[Heir.paternalSister] = Frac(1, 6); // تكملة الثلثين
    }
  }
  // الإخوة لأم: السدس لواحد، والتلت للاتنين أو أكتر بالتساوي
  if (c(Heir.maternalSibling) > 0) {
    fixed[Heir.maternalSibling] = h[Heir.maternalSibling] == 1 ? Frac(1, 6) : Frac(1, 3);
  }

  // العصبة بالترتيب: أول مجموعة موجودة بتاخد الباقي (الذكر ضعف الأنثى)
  final asabaGroups = <List<Heir>>[
    [Heir.son, Heir.daughter],
    [Heir.sonsSon, Heir.sonsDaughter],
    if (ascendant != null) [ascendant],
    [Heir.fullBrother, Heir.fullSister],
    if (fullSisterWithDaughters) [Heir.fullSister],
    [Heir.paternalBrother, Heir.paternalSister],
    if (c(Heir.paternalSister) > 0 && c(Heir.paternalBrother) == 0 && femaleDescendant && !fullSisterWithDaughters)
      [Heir.paternalSister],
  ];
  List<Heir>? asaba;
  for (final g in asabaGroups) {
    final male = g.first;
    final isMaleLed = male == Heir.son ||
        male == Heir.sonsSon ||
        male == Heir.father ||
        male == Heir.grandfather ||
        male == Heir.fullBrother ||
        male == Heir.paternalBrother;
    if (isMaleLed ? c(male) > 0 : g.every((x) => c(x) > 0)) {
      asaba = g;
      break;
    }
  }

  var total = fixed.values.fold<Frac>(Frac.zero, (a, b) => a + b);
  var awl = false;
  var radd = false;
  var unassigned = Frac.zero;
  final shares = <Heir, Frac>{...fixed};
  final asabaShares = <Heir, Frac>{};

  if (total > Frac.one) {
    awl = true;
    for (final k in shares.keys.toList()) {
      shares[k] = shares[k]! / total;
    }
    total = Frac.one;
  }
  final rest = Frac.one - total;
  if (!rest.isZero) {
    if (asaba != null) {
      // الذكر ضعف الأنثى: الأنثى سهم والذكر سهمين
      final male = asaba.first;
      final female = asaba.length > 1 ? asaba[1] : null;
      final isMaleLed = male == Heir.son ||
          male == Heir.sonsSon ||
          male == Heir.father ||
          male == Heir.grandfather ||
          male == Heir.fullBrother ||
          male == Heir.paternalBrother;
      final maleUnits = isMaleLed ? c(male) * 2 : 0;
      final femaleUnits = isMaleLed ? (female == null ? 0 : c(female)) : c(male);
      final units = maleUnits + femaleUnits;
      if (isMaleLed) {
        asabaShares[male] = rest.times(maleUnits).div(units);
        if (female != null && c(female) > 0) asabaShares[female] = rest.times(femaleUnits).div(units);
      } else {
        asabaShares[male] = rest;
      }
    } else {
      // الرد على أصحاب الفروض ماعدا الزوجين، بنسبة فروضهم
      final raddHeirs = shares.keys.where((k) => k != Heir.husband && k != Heir.wife).toList();
      if (raddHeirs.isEmpty) {
        unassigned = rest;
      } else {
        radd = true;
        final base = raddHeirs.fold<Frac>(Frac.zero, (a, k) => a + shares[k]!);
        for (final k in raddHeirs) {
          shares[k] = shares[k]! + rest * (shares[k]! / base);
        }
      }
    }
  }

  final out = <HeirShare>[];
  for (final x in Heir.values) {
    final f = shares[x];
    final a = asabaShares[x];
    if (f == null && a == null) continue;
    final sum = (f ?? Frac.zero) + (a ?? Frac.zero);
    if (sum.isZero) {
      blocked[x] = BlockReason.noResidue;
      continue;
    }
    out.add(HeirShare(x, h[x], sum, fixed: f != null, residuary: a != null));
  }
  // اللي ماخدش حاجة وهو مش محجوب: عاصب مالقاش باقي، أو عاصب أبعد من عاصب أقرب
  for (final x in Heir.values) {
    if (h[x] > 0 && !blocked.containsKey(x) && !out.any((s) => s.heir == x)) blocked[x] = BlockReason.noResidue;
  }
  return InheritanceResult(shares: out, blocked: blocked, awl: awl, radd: radd, unassigned: unassigned);
}
