import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/l10n/strings.dart';
import 'package:kashef_aldurar/screens/settings_screen.dart';

import 'home_test.dart' show pumpApp;

void main() {
  testWidgets('الإعدادات فيها رابط سياسة الخصوصية (جوجل بلاي بيطلبه جوه التطبيق)', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(S.t('settings')));
    await tester.pumpAndSettle();
    final tile = find.byKey(const ValueKey('settings_privacy'));
    await tester.scrollUntilVisible(tile, 150);
    expect(tile, findsOneWidget);
    expect(find.text(S.t('privacy_policy')), findsOneWidget);
    expect(SettingsScreen.privacyUrl, startsWith('https://waledoweida.com/apps/kashef/privacy/'));
  });
}
