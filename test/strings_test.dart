import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/features.dart';
import 'package:kashef_aldurar/l10n/strings.dart';
import 'package:kashef_aldurar/prayer/prayer_times.dart';

void main() {
  test('كل نص موجود بالعربي والإنجليزي ومش فاضي', () {
    for (final e in S.all.entries) {
      expect(e.value['ar']?.trim(), isNotEmpty, reason: '${e.key} ناقصه العربي');
      expect(e.value['en']?.trim(), isNotEmpty, reason: '${e.key} ناقصه الإنجليزي');
    }
  });

  test('كل ميزة ليها عنوان وسطر صغير باللغتين', () {
    for (final f in features) {
      expect(S.all.containsKey(f.titleKey), isTrue, reason: f.titleKey);
      expect(S.all.containsKey(f.subtitleKey), isTrue, reason: f.subtitleKey);
    }
  });

  test('أرقام المميزات مش متكررة وصالحة كاسم عدّاد', () {
    final ids = features.map((f) => f.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final id in ids) {
      expect(RegExp(r'^[a-z_]+$').hasMatch(id), isTrue, reason: id);
    }
  });

  test('أسماء الصلوات وطرق الحساب مترجمة', () {
    for (final p in Prayer.values) {
      expect(S.all.containsKey('p_${p.name}'), isTrue);
    }
    for (final m in calcMethods) {
      expect(S.all.containsKey(m.nameKey), isTrue);
    }
  });

  test('تغيير اللغة بيغيّر النص، والمفتاح الناقص مايوقّعش', () {
    S.lang = 'en';
    expect(S.t('app_name'), 'Kashef Al-Durar');
    S.lang = 'ar';
    expect(S.t('app_name'), 'كاشف الدرر');
    expect(S.t('missing_key_xyz'), 'missing_key_xyz');
  });
}
