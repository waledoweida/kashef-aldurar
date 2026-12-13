import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/qibla/qibla.dart';
import 'package:kashef_aldurar/qibla/qibla_screen.dart';

import 'home_test.dart' show pumpApp, openFeature, goBack;

void main() {
  group('حساب القبلة', () {
    // القيم المنشورة لاتجاه القبلة من الشمال الحقيقي
    test('اتجاه القبلة لمدن معروفة', () {
      expect(qiblaBearing(30.0444, 31.2357), closeTo(136.14, 0.05)); // القاهرة
      expect(qiblaBearing(51.5074, -0.1278), closeTo(118.99, 0.05)); // لندن
      expect(qiblaBearing(40.7128, -74.0060), closeTo(58.48, 0.05)); // نيويورك
      expect(qiblaBearing(-6.2088, 106.8456), closeTo(295.15, 0.05)); // جاكرتا
    });

    test('المسافة للكعبة', () {
      expect(distanceToKaabaKm(30.0444, 31.2357), closeTo(1287, 5));
      expect(distanceToKaabaKm(51.5074, -0.1278), closeTo(4794, 10));
      expect(distanceToKaabaKm(kaabaLat, kaabaLng), closeTo(0, 0.001));
    });

    test('أقصر لفّة واتجاه الكلام', () {
      expect(turnBy(350, 10), closeTo(20, 1e-9));
      expect(turnBy(10, 350), closeTo(-20, 1e-9));
      expect(turnBy(0, 180).abs(), closeTo(180, 1e-9));
      expect(turnBy(136, 136), 0);
      expect(compassPoint(136), 3); // الجنوب الشرقي
      expect(compassPoint(359), 0);
      expect(compassPoint(295), 7); // 295 أقرب للشمال الغربي (315) من الغرب (270)
    });
  });

  group('شاشة القبلة', () {
    late StreamController<CompassReading> ctrl;
    tearDown(() => Compass.stream = (lat, lng) => Stream.error('no_sensor'));

    Future<void> open(WidgetTester tester) async {
      ctrl = StreamController<CompassReading>.broadcast(sync: true);
      Compass.stream = (lat, lng) => ctrl.stream;
      await pumpApp(tester);
      await openFeature(tester, 'qibla');
      await tester.pumpAndSettle();
      expect(find.byType(QiblaScreen), findsOneWidget);
      expect(ctrl.hasListener, isTrue, reason: 'listener');
    }

    String guide(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('qibla_guide'))).data!;

    testWidgets('بيقول لف يمين أو شمال، وبيخضرّ لما تبقى في اتجاه القبلة', (tester) async {
      await open(tester);
      expect(guide(tester), contains('البوصلة'));
      expect(tester.widget<Text>(find.byKey(const ValueKey('qibla_place'))).data, 'القاهرة');
      expect(tester.widget<Text>(find.byKey(const ValueKey('qibla_bearing'))).data, degrees('136.1'));
      expect(tester.widget<Text>(find.byKey(const ValueKey('qibla_distance'))).data, '1,287');

      ctrl.add(const CompassReading(90, 3));
      await tester.pump();
      expect(guide(tester), 'لف يمين ${degrees(46)}');
      ctrl.add(const CompassReading(200, 3));
      await tester.pump();
      // التنعيم: أول قراية بتتاخد زي ما هي، وبعدها الإبرة بتقرّب بالتدريج
      for (var i = 0; i < 60; i++) {
        ctrl.add(const CompassReading(200, 3));
        await tester.pump();
      }
      expect(guide(tester), 'لف شمال ${degrees(64)}');
      for (var i = 0; i < 60; i++) {
        ctrl.add(const CompassReading(137, 3));
        await tester.pump();
      }
      expect(guide(tester), 'إنت في اتجاه القبلة');
      expect(find.byKey(const ValueKey('qibla_calibrate')), findsNothing);
      ctrl.add(const CompassReading(137, 1));
      await tester.pump();
      expect(find.byKey(const ValueKey('qibla_calibrate')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await goBack(tester);
      expect(ctrl.hasListener, isFalse);
    });

    testWidgets('رعشة الإيد حوالين القبلة ماتطلّعكش منها، وبعدها لو بعدت بجد بتطلع', (tester) async {
      await open(tester);
      Future<void> hold(double h) async {
        for (var i = 0; i < 60; i++) {
          ctrl.add(CompassReading(h, 3));
          await tester.pump();
        }
      }

      await hold(136);
      expect(guide(tester), 'إنت في اتجاه القبلة');
      await hold(141); // 5 درجات: لسه جوه
      expect(guide(tester), 'إنت في اتجاه القبلة');
      await hold(146); // 10 درجات: طلعت
      expect(guide(tester), 'لف شمال ${degrees(10)}');
      await hold(141); // 5 درجات وإنت راجع: لسه برّه لحد ما توصل لـ3
      expect(guide(tester), 'لف شمال ${degrees(5)}');
      await hold(138);
      expect(guide(tester), 'إنت في اتجاه القبلة');
    });

    testWidgets('البوصلة بتقف لما التطبيق يروح في الخلفية وترجع لما يرجع', (tester) async {
      await open(tester);
      expect(ctrl.hasListener, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(ctrl.hasListener, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(ctrl.hasListener, isTrue);
    });

    testWidgets('من غير حساس بوصلة بيقول الاتجاه بالكلام', (tester) async {
      await open(tester);
      ctrl.addError('no_sensor');
      await tester.pump();
      expect(guide(tester), contains('الجنوب الشرقي'));
      expect(tester.takeException(), isNull);
    });
  });
}
