import 'dart:async';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../features.dart';
import '../l10n/strings.dart';
import '../prayer/prayer_times.dart';
import '../screens/feature_router.dart';
import '../services/analytics.dart';
import '../theme.dart';

/// الوقت اللي الرئيسية بتحسب منه. الاختبارات بتغيّره عشان تجرّب أوقات اليوم المختلفة.
@visibleForTesting
DateTime Function() homeClock = DateTime.now;

/// ساعة الصلاة بالشكل القصير اللي في الكارت (4:57)
String shortTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')}';
}

/// العدد مع الكلمة بالفصحى: دقيقة واحدة، دقيقتان، 3 دقائق، 11 دقيقة
String _countAr(int n, String one, String two, String few) {
  if (n == 1) return one;
  if (n == 2) return two;
  final r = n % 100;
  if (r >= 3 && r <= 10) return '$n $few';
  return '$n $one';
}

/// المتبقي بالدقايق، ولو أكتر من ساعة بالساعات والدقايق
String remainingText(Duration d) {
  final mins = (d.inSeconds / 60).ceil().clamp(0, 24 * 60);
  final h = mins ~/ 60, m = mins % 60;
  if (!S.isAr) {
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }
  final hs = _countAr(h, 'ساعة', 'ساعتان', 'ساعات');
  final ms = _countAr(m, 'دقيقة', 'دقيقتان', 'دقائق');
  if (h == 0) return mins == 1 ? 'دقيقة واحدة' : ms;
  if (m == 0) return h == 1 ? 'ساعة واحدة' : hs;
  return '${h == 1 ? 'ساعة' : hs} و${m == 1 ? 'دقيقة' : ms}';
}

/// أذكار الصباح من الفجر للضهر، والمساء من العصر للعشاء (نفس أوقات التذكير اللي في الإعدادات تقريبًا)
String? adhkarNow(DayPrayerTimes t, DateTime now) {
  if (!now.isBefore(t[Prayer.fajr]) && now.isBefore(t[Prayer.dhuhr])) return 'morning';
  if (!now.isBefore(t[Prayer.asr]) && now.isBefore(t[Prayer.isha])) return 'evening';
  return null;
}

void _open(BuildContext context, String id) {
  final f = features.firstWhere((f) => f.id == id);
  Analytics.feature(f.id);
  Navigator.push(context, MaterialPageRoute(builder: (_) => screenFor(f, AppScope.of(context))));
}

/// أعلى الرئيسية: الصلاة القادمة والمتبقي ومواقيت اليوم، وتحتها «ابدأ أذكار الصباح/المساء» في وقتها
class PrayerHomeSection extends StatefulWidget {
  const PrayerHomeSection({super.key});

  @override
  State<PrayerHomeSection> createState() => _PrayerHomeSectionState();
}

class _PrayerHomeSectionState extends State<PrayerHomeSection> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  /// بنحدّث أول كل دقيقة، مش كل ثانية، عشان البطارية
  void _schedule() {
    final now = homeClock();
    final wait = Duration(seconds: 60 - now.second, milliseconds: -now.millisecond);
    _tick = Timer(wait, () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prayer = AppScope.of(context).prayer;
    return ListenableBuilder(
      listenable: prayer,
      builder: (context, _) {
        final now = homeClock();
        final today = prayer.timesFor(now);
        final next = prayer.next(now);
        final adhkar = adhkarNow(today, now);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _PrayerCard(today: today, next: next, now: now),
          if (adhkar != null) ...[
            const SizedBox(height: 12),
            _AdhkarPrompt(kind: adhkar),
          ],
        ]);
      },
    );
  }
}

class _PrayerCard extends StatelessWidget {
  final DayPrayerTimes today;
  final NextPrayer next;
  final DateTime now;
  const _PrayerCard({required this.today, required this.next, required this.now});

  String _name(Prayer p) => p == Prayer.dhuhr && today.date.weekday == DateTime.friday ? 'p_jumuah' : 'p_${p.name}';

  @override
  Widget build(BuildContext context) {
    // الصلاة الجاية بعد العشاء هي فجر بكرة، فبنعلّم الفجر
    final highlight = next.prayer;
    final nextName =
        next.prayer == Prayer.dhuhr && next.time.weekday == DateTime.friday ? 'p_jumuah' : 'p_${next.prayer.name}';
    return Material(
      key: const ValueKey('home_prayer_card'),
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => _open(context, 'prayer'),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.navy, AppColors.navyDark],
            ),
            boxShadow: [
              BoxShadow(color: AppColors.navyDark.withValues(alpha: 0.25), blurRadius: 12, offset: Offset.zero)
            ],
          ),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(S.t('home_next_prayer'), style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(S.t(nextName),
                        key: const ValueKey('home_next_name'),
                        style: const TextStyle(color: AppColors.goldLight, fontSize: 30, fontWeight: FontWeight.w900)),
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(S.t('home_left'), style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(remainingText(next.time.difference(now)),
                        key: const ValueKey('home_remaining'),
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            LayoutBuilder(builder: (context, box) {
              final step = box.maxWidth / Prayer.values.length;
              final dot = (step * 0.72).clamp(30.0, 46.0);
              return Stack(children: [
                // الخط الدهبي اللي بيوصل الصلوات
                Positioned(
                  top: dot / 2 - 2,
                  left: step / 2,
                  right: step / 2,
                  child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(2))),
                ),
                Row(children: [
                  for (final p in Prayer.values)
                    SizedBox(
                      width: step,
                      child: _Stop(
                        prayer: p,
                        name: S.t(_name(p)),
                        time: shortTime(today[p]),
                        size: dot,
                        on: p == highlight,
                      ),
                    ),
                ]),
              ]);
            }),
          ]),
        ),
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  final Prayer prayer;
  final String name;
  final String time;
  final double size;
  final bool on;
  const _Stop({required this.prayer, required this.name, required this.time, required this.size, required this.on});

  IconData get _icon => switch (prayer) {
        Prayer.fajr => Icons.wb_twilight_rounded,
        Prayer.sunrise => Icons.light_mode_outlined,
        Prayer.dhuhr => Icons.light_mode_rounded,
        Prayer.asr => Icons.wb_sunny_outlined,
        Prayer.maghrib => Icons.wb_twilight_rounded,
        Prayer.isha => Icons.nightlight_round,
      };

  @override
  Widget build(BuildContext context) {
    return Column(key: ValueKey('home_stop_${prayer.name}'), children: [
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [AppColors.goldLight, AppColors.gold]),
          border: on ? Border.all(color: Colors.white, width: 3) : null,
          boxShadow: on ? [BoxShadow(color: AppColors.goldLight.withValues(alpha: 0.7), blurRadius: 14)] : null,
        ),
        child: Icon(_icon, size: size * 0.48, color: AppColors.navyDark),
      ),
      const SizedBox(height: 6),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(name,
            style: TextStyle(
                color: on ? AppColors.goldLight : Colors.white70,
                fontSize: 12.5,
                fontWeight: on ? FontWeight.w800 : FontWeight.w500)),
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(time,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                color: on ? Colors.white : Colors.white70,
                fontSize: 14,
                fontWeight: on ? FontWeight.w800 : FontWeight.w600)),
      ),
    ]);
  }
}

class _AdhkarPrompt extends StatelessWidget {
  final String kind;
  const _AdhkarPrompt({required this.kind});

  @override
  Widget build(BuildContext context) {
    final morning = kind == 'morning';
    void go() {
      Analytics.action('home', 'adhkar_$kind');
      _open(context, morning ? 'morning' : 'evening');
    }

    return Material(
      key: ValueKey('home_adhkar_$kind'),
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: go,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(colors: [AppColors.sand, AppColors.goldLight]),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
          ),
          child: Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.navy,
                border: Border.all(color: AppColors.gold, width: 2),
              ),
              child: Icon(morning ? Icons.wb_sunny_rounded : Icons.nightlight_round, color: AppColors.goldLight),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // «الآن» لازقة في آخر الجملة، ولو الجملة نزلت سطرين بتنزل معاها
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: S.t(morning ? 'home_start_morning' : 'home_start_evening')),
                    const TextSpan(text: ' '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(10)),
                        child: Text(S.t('home_now'),
                            style:
                                const TextStyle(color: AppColors.goldLight, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ]),
                  style: const TextStyle(color: AppColors.navyDark, fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(S.t(morning ? 'home_after_fajr' : 'home_after_asr'),
                    style: TextStyle(color: AppColors.navyDark.withValues(alpha: 0.7), fontSize: 13)),
              ]),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const ValueKey('home_adhkar_start'),
              onPressed: go,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(S.t('home_start'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(width: 2),
                // السهم بيشاور لقدّام: للشمال في العربي
                const Icon(Icons.chevron_right_rounded, color: AppColors.goldLight, size: 20),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
