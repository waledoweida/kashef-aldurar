import 'dart:async';
import 'dart:math' as math;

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

    // مصفوفة دوران زي اللي بيبعتها أندرويد: لفّة حوالين الأرض (yaw من الشمال مع عقارب الساعة)،
    // وبعدين رفع راس الموبايل (pitch: 0 نايم، 90 واقف قدامك)، وبعدين ميلة حوالين الشاشة (twist)
    List<double> rotation(double yaw, double pitch, [double twist = 0]) {
      List<List<double>> mul(List<List<double>> a, List<List<double>> b) => [
            for (var i = 0; i < 3; i++)
              [for (var j = 0; j < 3; j++) a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j]]
          ];
      List<List<double>> rz(double d) {
        final c = math.cos(d * math.pi / 180), s = math.sin(d * math.pi / 180);
        return [
          [c, s, 0],
          [-s, c, 0],
          [0, 0, 1]
        ];
      }

      final c = math.cos(pitch * math.pi / 180), s = math.sin(pitch * math.pi / 180);
      final rx = [
        [1.0, 0.0, 0.0],
        [0.0, c, -s],
        [0.0, s, c]
      ];
      return mul(mul(rz(yaw), rx), rz(twist)).expand((row) => row).toList();
    }

    test('البوصلة بتقيس اللي قدّامك والموبايل نايم أو واقف أو في النص', () {
      for (var yaw = 0.0; yaw < 360; yaw += 15) {
        for (var pitch = 0.0; pitch <= 90; pitch += 5) {
          expect(turnBy(yaw, forwardHeading(rotation(yaw, pitch))).abs(), lessThan(1e-6),
              reason: 'yaw $yaw pitch $pitch');
        }
      }
      // وهو واقف قدامك، ميلة الإيد يمين أو شمال ماتغيّرش الاتجاه
      for (final twist in [-20.0, 20.0]) {
        expect(turnBy(136, forwardHeading(rotation(136, 90, twist))).abs(), lessThan(1e-6));
        expect(turnBy(136, forwardHeading(rotation(136, 80, twist))).abs(), lessThan(1));
      }
      // وهو نايم، لفّته حوالين الشاشة هي لفّة الاتجاه نفسه
      expect(forwardHeading(rotation(100, 0, 20)), closeTo(120, 1e-6));
    });

    test('القراية من أندرويد: الانحراف المغناطيسي، وواقف ولا نايم', () {
      final flat = CompassReading.fromRotation(rotation(130, 10), 5, 3);
      expect(flat.heading, closeTo(135, 1e-6));
      expect(flat.upright, isFalse);
      final up = CompassReading.fromRotation(rotation(358, 85), 4, 2);
      expect(up.heading, closeTo(2, 1e-6));
      expect(up.upright, isTrue);
      expect(up.accuracy, 2);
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
      expect(guide(tester), 'استدر يمينًا ${degrees(46)}');
      ctrl.add(const CompassReading(200, 3));
      await tester.pump();
      // التنعيم: أول قراية بتتاخد زي ما هي، وبعدها الإبرة بتقرّب بالتدريج
      for (var i = 0; i < 60; i++) {
        ctrl.add(const CompassReading(200, 3));
        await tester.pump();
      }
      expect(guide(tester), 'استدر يسارًا ${degrees(64)}');
      for (var i = 0; i < 60; i++) {
        ctrl.add(const CompassReading(137, 3));
        await tester.pump();
      }
      expect(guide(tester), 'أنت في اتجاه القبلة');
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
      expect(guide(tester), 'أنت في اتجاه القبلة');
      await hold(141); // 5 درجات: لسه جوه
      expect(guide(tester), 'أنت في اتجاه القبلة');
      await hold(146); // 10 درجات: طلعت
      expect(guide(tester), 'استدر يسارًا ${degrees(10)}');
      await hold(141); // 5 درجات وإنت راجع: لسه برّه لحد ما توصل لـ3
      expect(guide(tester), 'استدر يسارًا ${degrees(5)}');
      await hold(138);
      expect(guide(tester), 'أنت في اتجاه القبلة');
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
