import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/calculator/inheritance.dart';

InheritanceResult calc(Map<Heir, int> m) => calculateInheritance(Heirs(m));

void expectShare(InheritanceResult r, Heir h, Frac f) {
  expect(r.of(h)?.share, f, reason: '$h');
}

void main() {
  group('Frac', () {
    test('بيبسّط ويجمع', () {
      expect(Frac(2, 4), Frac(1, 2));
      expect(Frac(1, 6) + Frac(1, 3), Frac(1, 2));
      expect(Frac(1, 2) / Frac(7, 6), Frac(3, 7));
      expect(Frac(3, 4).toString(), '3/4');
    });
  });

  group('مدخلات', () {
    test('مفيش ورثة', () => expect(calc({}).problem, InheritanceProblem.none));
    test('زوج وزوجة مع بعض', () => expect(calc({Heir.husband: 1, Heir.wife: 1}).problem, InheritanceProblem.invalid));
    test('خمس زوجات', () => expect(calc({Heir.wife: 5}).problem, InheritanceProblem.invalid));
    test('أبين', () => expect(calc({Heir.father: 2}).problem, InheritanceProblem.invalid));
  });

  group('فروض وتعصيب', () {
    test('ابن وبنت: للذكر مثل حظ الأنثيين', () {
      final r = calc({Heir.son: 1, Heir.daughter: 1});
      expectShare(r, Heir.son, Frac(2, 3));
      expectShare(r, Heir.daughter, Frac(1, 3));
    });

    test('زوجة وابن وبنت', () {
      final r = calc({Heir.wife: 1, Heir.son: 1, Heir.daughter: 1});
      expectShare(r, Heir.wife, Frac(1, 8));
      expectShare(r, Heir.son, Frac(7, 12));
      expectShare(r, Heir.daughter, Frac(7, 24));
    });

    test('زوجتين وابن: التمن بينهم', () {
      final r = calc({Heir.wife: 2, Heir.son: 1});
      expectShare(r, Heir.wife, Frac(1, 8));
      expect(r.of(Heir.wife)!.perPerson, Frac(1, 16));
      expectShare(r, Heir.son, Frac(7, 8));
    });

    test('زوج وبنت وأب: الأب فرض وتعصيب', () {
      final r = calc({Heir.husband: 1, Heir.daughter: 1, Heir.father: 1});
      expectShare(r, Heir.husband, Frac(1, 4));
      expectShare(r, Heir.daughter, Frac(1, 2));
      expectShare(r, Heir.father, Frac(1, 4));
      expect(r.of(Heir.father)!.fixed && r.of(Heir.father)!.residuary, isTrue);
    });

    test('أب وابن', () {
      final r = calc({Heir.father: 1, Heir.son: 1});
      expectShare(r, Heir.father, Frac(1, 6));
      expectShare(r, Heir.son, Frac(5, 6));
    });

    test('بنت وبنت ابن وأخت شقيقة: تكملة الثلثين والأخت عصبة مع البنات', () {
      final r = calc({Heir.daughter: 1, Heir.sonsDaughter: 1, Heir.fullSister: 1});
      expectShare(r, Heir.daughter, Frac(1, 2));
      expectShare(r, Heir.sonsDaughter, Frac(1, 6));
      expectShare(r, Heir.fullSister, Frac(1, 3));
    });

    test('أم وأخين لأم وأخ شقيق', () {
      final r = calc({Heir.mother: 1, Heir.maternalSibling: 2, Heir.fullBrother: 1});
      expectShare(r, Heir.mother, Frac(1, 6));
      expectShare(r, Heir.maternalSibling, Frac(1, 3));
      expectShare(r, Heir.fullBrother, Frac(1, 2));
    });

    test('العُمَريّة: زوجة وأب وأم', () {
      final r = calc({Heir.wife: 1, Heir.father: 1, Heir.mother: 1});
      expectShare(r, Heir.wife, Frac(1, 4));
      expectShare(r, Heir.mother, Frac(1, 4));
      expectShare(r, Heir.father, Frac(1, 2));
    });

    test('العُمَريّة: زوج وأب وأم', () {
      final r = calc({Heir.husband: 1, Heir.father: 1, Heir.mother: 1});
      expectShare(r, Heir.husband, Frac(1, 2));
      expectShare(r, Heir.mother, Frac(1, 6));
      expectShare(r, Heir.father, Frac(1, 3));
    });

    test('جدتين يقتسموا السدس', () {
      final r = calc({Heir.maternalGrandmother: 1, Heir.paternalGrandmother: 1, Heir.son: 1});
      expectShare(r, Heir.maternalGrandmother, Frac(1, 12));
      expectShare(r, Heir.paternalGrandmother, Frac(1, 12));
      expectShare(r, Heir.son, Frac(5, 6));
    });
  });

  group('الحجب', () {
    test('الابن يحجب ابن الابن والإخوة', () {
      final r = calc({Heir.son: 1, Heir.sonsSon: 1, Heir.fullBrother: 1, Heir.maternalSibling: 1});
      expectShare(r, Heir.son, Frac.one);
      expect(r.blocked[Heir.sonsSon], BlockReason.bySon);
      expect(r.blocked[Heir.fullBrother], BlockReason.byMaleDescendant);
      expect(r.blocked[Heir.maternalSibling], BlockReason.byDescendant);
    });

    test('الأب يحجب الجد والإخوة', () {
      final r = calc({Heir.father: 1, Heir.grandfather: 1, Heir.fullSister: 1});
      expectShare(r, Heir.father, Frac.one);
      expect(r.blocked[Heir.grandfather], BlockReason.byFather);
      expect(r.blocked[Heir.fullSister], BlockReason.byFather);
    });

    test('بنتين يحجبوا بنت الابن لو مفيش ابن ابن', () {
      final r = calc({Heir.daughter: 2, Heir.sonsDaughter: 1, Heir.fullBrother: 1});
      expectShare(r, Heir.daughter, Frac(2, 3));
      expect(r.blocked[Heir.sonsDaughter], BlockReason.byDaughtersTwoThirds);
      expectShare(r, Heir.fullBrother, Frac(1, 3));
    });

    test('الأخ الشقيق يحجب الأخ لأب', () {
      final r = calc({Heir.fullBrother: 1, Heir.paternalBrother: 1});
      expectShare(r, Heir.fullBrother, Frac.one);
      expect(r.blocked[Heir.paternalBrother], BlockReason.byFullBrother);
    });

    test('العاصب مالقاش باقي', () {
      final r = calc({Heir.husband: 1, Heir.mother: 1, Heir.maternalSibling: 2, Heir.paternalBrother: 1});
      // 1/2 + 1/6 + 1/3 = 1
      expect(r.blocked[Heir.paternalBrother], BlockReason.noResidue);
    });
  });

  group('العول والرد', () {
    test('زوج وأختين شقيقتين: عول لسبعة', () {
      final r = calc({Heir.husband: 1, Heir.fullSister: 2});
      expect(r.awl, isTrue);
      expectShare(r, Heir.husband, Frac(3, 7));
      expectShare(r, Heir.fullSister, Frac(4, 7));
    });

    test('المنبرية: زوجة وبنتين وأب وأم، عول لسبعة وعشرين', () {
      final r = calc({Heir.wife: 1, Heir.daughter: 2, Heir.father: 1, Heir.mother: 1});
      expect(r.awl, isTrue);
      expectShare(r, Heir.wife, Frac(1, 9));
      expectShare(r, Heir.daughter, Frac(16, 27));
      expectShare(r, Heir.father, Frac(4, 27));
      expectShare(r, Heir.mother, Frac(4, 27));
    });

    test('بنت وأم: رد', () {
      final r = calc({Heir.daughter: 1, Heir.mother: 1});
      expect(r.radd, isTrue);
      expectShare(r, Heir.daughter, Frac(3, 4));
      expectShare(r, Heir.mother, Frac(1, 4));
    });

    test('زوج وبنت: الزوج مالوش رد', () {
      final r = calc({Heir.husband: 1, Heir.daughter: 1});
      expectShare(r, Heir.husband, Frac(1, 4));
      expectShare(r, Heir.daughter, Frac(3, 4));
    });

    test('زوج لوحده: الباقي مالوش حد في الحاسبة', () {
      final r = calc({Heir.husband: 1});
      expectShare(r, Heir.husband, Frac(1, 2));
      expect(r.unassigned, Frac(1, 2));
    });

    test('مجموع الأنصبة دايمًا واحد لما يكون في عاصب أو رد', () {
      for (final m in [
        {Heir.wife: 3, Heir.son: 2, Heir.daughter: 3, Heir.mother: 1},
        {Heir.husband: 1, Heir.mother: 1, Heir.fullSister: 1, Heir.paternalSister: 1},
        {Heir.daughter: 1, Heir.sonsDaughter: 2, Heir.maternalGrandmother: 1},
      ]) {
        final r = calc(m);
        final total = r.shares.fold<Frac>(Frac.zero, (a, s) => a + s.share) + r.unassigned;
        expect(total, Frac.one, reason: '$m');
      }
    });
  });

  group('مسائل فيها خلاف', () {
    test('الجد مع الإخوة', () => expect(calc({Heir.grandfather: 1, Heir.fullBrother: 1}).problem, InheritanceProblem.grandfatherWithSiblings));
    test('المشرّكة', () {
      expect(calc({Heir.husband: 1, Heir.mother: 1, Heir.maternalSibling: 2, Heir.fullBrother: 1}).problem,
          InheritanceProblem.musharraka);
    });
  });

  group('الجدة لأب مع الأب (تصحيح على المصدر)', () {
    // المصادر:
    // «تسهيل الفرائض» لابن عثيمين، ص69: «فالأب يحجب الأجداد لأنهم من جنسه ولا يحجب الجدات لأنهن من غير جنسه».
    // «تسهيل الفرائض» ص70: «كل من أدلى بواسطة حجبته تلك الواسطة، إلا الإخوة من الأم … وإلا الجدة أم الأب وأم الجد فإنها تدلي بهما وترث معهما».
    // «الفرائض» للاحم، ص53: «فإن الأم تحجب الجدة، والأب يحجب الجد … وتشترك معهم في هذا الحكم الجدة أم الأب فإنها ترث مع ابنها الأب وقد أدلت به».
    // (المكتبة الشاملة: shamela.ws/book/11095 ص69-70، shamela.ws/book/31238 ص53)
    test('أب وجدة لأب وابن: الجدة سدس والأب سدس والباقي للابن', () {
      final r = calc({Heir.father: 1, Heir.paternalGrandmother: 1, Heir.son: 1});
      expectShare(r, Heir.paternalGrandmother, Frac(1, 6));
      expectShare(r, Heir.father, Frac(1, 6));
      expectShare(r, Heir.son, Frac(2, 3));
      expect(r.blocked.containsKey(Heir.paternalGrandmother), isFalse);
    });

    test('أب وجدة لأب: الجدة سدس والباقي للأب', () {
      final r = calc({Heir.father: 1, Heir.paternalGrandmother: 1});
      expectShare(r, Heir.paternalGrandmother, Frac(1, 6));
      expectShare(r, Heir.father, Frac(5, 6));
    });

    test('أب وجدة لأب وبنت', () {
      final r = calc({Heir.father: 1, Heir.paternalGrandmother: 1, Heir.daughter: 1});
      expectShare(r, Heir.daughter, Frac(1, 2));
      expectShare(r, Heir.paternalGrandmother, Frac(1, 6));
      expectShare(r, Heir.father, Frac(1, 3));
    });

    test('أب وجدة لأب وزوجة', () {
      final r = calc({Heir.father: 1, Heir.paternalGrandmother: 1, Heir.wife: 1});
      expectShare(r, Heir.wife, Frac(1, 4));
      expectShare(r, Heir.paternalGrandmother, Frac(1, 6));
      expectShare(r, Heir.father, Frac(7, 12));
    });

    test('الأم لسه بتحجب الجدة لأب، والجد لسه محجوب بالأب', () {
      final r1 = calc({Heir.mother: 1, Heir.paternalGrandmother: 1});
      expect(r1.blocked[Heir.paternalGrandmother], BlockReason.byMother);
      final r2 = calc({Heir.father: 1, Heir.grandfather: 1, Heir.paternalGrandmother: 1});
      expect(r2.blocked[Heir.grandfather], BlockReason.byFather);
      expectShare(r2, Heir.paternalGrandmother, Frac(1, 6));
    });
  });
}
