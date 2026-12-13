import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../tasbeeh/tasbeeh_screen.dart' show formatCount;
import '../tasbeeh/tasbeeh_stats_screen.dart';
import '../theme.dart';
import 'salawat_store.dart';

/// إحصائيات الصلاة على النبي ﷺ: النهارده وامبارح والشهر ده والشهر اللي فات ومن الأول،
/// والأيام المتتالية، وأعمدة يوم بيوم، والمحطات اللي وصلها
class SalawatStatsScreen extends StatefulWidget {
  const SalawatStatsScreen({super.key});

  @override
  State<SalawatStatsScreen> createState() => _SalawatStatsScreenState();
}

class _SalawatStatsScreenState extends State<SalawatStatsScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).salawat;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('tasbeeh_stats'))),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          key: const ValueKey('salawat_stats_list'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            StatsHero(
              title: S.t('f_salawat'),
              today: s.today,
              total: s.total,
              streak: s.streak,
              best: s.bestDay,
            ),
            const SizedBox(height: 12),
            _periods(s),
            const SizedBox(height: 12),
            StatsSection(
              title: S.t('tasbeeh_daily'),
              trailing: SegmentedButton<int>(
                key: const ValueKey('salawat_stats_days'),
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(value: 7, label: Text(S.t('tasbeeh_7'))),
                  ButtonSegment(value: 30, label: Text(S.t('tasbeeh_30'))),
                ],
                selected: {_days},
                onSelectionChanged: (v) => setState(() => _days = v.first),
              ),
              child: SizedBox(height: 170, child: DailyBars(values: s.daily(_days))),
            ),
            const SizedBox(height: 12),
            _milestones(s),
          ],
        ),
      ),
    );
  }

  Widget _periods(SalawatStore s) {
    Widget tile(String key, String label, int v) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: AppColors.gold.withValues(alpha: 0.10),
              ),
              child: Column(children: [
                FittedBox(
                  child: Text(formatCount(v),
                      key: ValueKey('salawat_stat_$key'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 2),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ]),
            ),
          ),
        );
    return StatsSection(
      title: S.t('salawat_periods'),
      child: Column(children: [
        Row(children: [
          tile('today', S.t('tasbeeh_today'), s.today),
          tile('yesterday', S.t('tasbeeh_yesterday'), s.yesterday),
          tile('week', S.t('tasbeeh_week'), s.lastDays(7)),
        ]),
        Row(children: [
          tile('month', S.t('salawat_this_month'), s.thisMonth),
          tile('last_month', S.t('salawat_last_month'), s.lastMonth),
          tile('goal_streak', S.t('salawat_goal_streak'), s.goalStreak),
        ]),
      ]),
    );
  }

  Widget _milestones(SalawatStore s) {
    final current = s.inCurrent;
    return StatsSection(
      title: S.t('salawat_milestones'),
      child: Column(children: [
        for (final m in salawatMilestones)
          ListTile(
            key: ValueKey('salawat_ms_$m'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              current >= m || (m == salawatGoal && s.millions > 0) ? Icons.check_circle_rounded : Icons.flag_outlined,
              color: current >= m || (m == salawatGoal && s.millions > 0) ? AppColors.gold : AppColors.textMuted,
            ),
            title: Text(formatCount(m), style: const TextStyle(fontWeight: FontWeight.w700)),
            trailing: current >= m || (m == salawatGoal && s.millions > 0)
                ? null
                : Text('${S.t('salawat_remaining')} ${formatCount(m - current)}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
      ]),
    );
  }
}
