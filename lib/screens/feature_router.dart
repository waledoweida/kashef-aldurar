import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../calculator/calculator_screen.dart';
import '../content/adhkar_screen.dart';
import '../content/book_screen.dart';
import '../features.dart';
import '../l10n/strings.dart';
import '../library/library_screen.dart';
import '../prayer/prayer_screen.dart';
import '../quran/quran_audio_screen.dart';
import '../radio/radio_screen.dart';
import '../tasbeeh/tasbeeh_screen.dart';
import '../theme.dart';

/// كل ميزة بتفتح شاشتها من هنا. المميزات اللي محتواها لسه بيتجهّز بتفتح
/// شاشة «قريبًا» بدل ما الكارت يختفي، عشان شكل الرئيسية يفضل ثابت.
Widget screenFor(Feature f, AppState state) => switch (f.id) {
      'quran_audio' => const QuranAudioScreen(),
      'prayer' => const PrayerScreen(),
      'tasbeeh' => const TasbeehScreen(),
      'radio' => const RadioScreen(),
      'calculator' => const CalculatorScreen(),
      'library' => const LibraryScreen(),
      'morning' || 'evening' => AdhkarScreen(kind: f.id),
      'hisn' || 'nawawi' || 'fadail' || 'islam' => BookScreen(bookId: f.id),
      _ => ComingSoonScreen(feature: f),
    };

class ComingSoonScreen extends StatelessWidget {
  final Feature feature;
  const ComingSoonScreen({super.key, required this.feature});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t(feature.titleKey))),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(feature.icon, size: 72, color: AppColors.gold),
            const SizedBox(height: 16),
            Text(S.t('coming_soon'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          ]),
        ),
      ),
    );
  }
}
