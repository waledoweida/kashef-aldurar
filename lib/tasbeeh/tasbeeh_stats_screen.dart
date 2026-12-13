import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import 'tasbeeh_screen.dart' show dhikrLabel, formatCount;
import 'tasbeeh_store.dart';

/// إحصائيات المستخدم لوحده: لكل الأذكار أو لذكر واحد، يوم بيوم ولآخر أسبوع وشهر وسنة
class TasbeehStatsScreen extends StatefulWidget {
  const TasbeehStatsScreen({super.key});

  @override
  State<TasbeehStatsScreen> createState() => _TasbeehStatsScreenState();
}

const _periodKeys = {
  StatsPeriod.today: 'tasbeeh_today',
  StatsPeriod.yesterday: 'tasbeeh_yesterday',
  StatsPeriod.week: 'tasbeeh_week',
  StatsPeriod.month: 'tasbeeh_month',
  StatsPeriod.year: 'tasbeeh_year',
};

class _TasbeehStatsScreenState extends State<TasbeehStatsScreen> {
  /// null = كل الأذكار
  String? _id;
  int _days = 7;
  StatsPeriod _rank = StatsPeriod.month;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).tasbeeh;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('tasbeeh_stats'))),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          if (_id != null && s.byId(_id!) == null) _id = null;
          final total = _id == null ? s.lifetime : s.perDhikr(_id!);
          return ListView(
            key: const ValueKey('stats_list'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              _filter(s),
              const SizedBox(height: 12),
              StatsHero(
                title: _id == null ? S.t('tasbeeh_all_dhikr') : dhikrLabel(s.byId(_id!)!),
                today: s.count(StatsPeriod.today, id: _id),
                total: total,
                streak: s.streak(id: _id),
                best: s.bestDay(id: _id),
              ),
              const SizedBox(height: 12),
              _periodGrid(s),
              const SizedBox(height: 12),
              _chart(s),
              if (_id == null) ...[
                const SizedBox(height: 12),
                _ranking(s),
              ],
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(S.t('tasbeeh_private'),
                      textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }

  Widget _filter(TasbeehStore s) {
    final items = <(String?, String)>[
      (null, S.t('tasbeeh_all_dhikr')),
      for (final d in s.all) (d.id, dhikrLabel(d)),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (id, label) = items[i];
          return ChoiceChip(
            key: ValueKey('stats_filter_${id ?? 'all'}'),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            selected: _id == id,
            selectedColor: AppColors.gold.withValues(alpha: 0.25),
            onSelected: (_) => setState(() => _id = id),
          );
        },
      ),
    );
  }

  /// النهارده وامبارح وآخر أسبوع وشهر وسنة في شبكة واحدة
  Widget _periodGrid(TasbeehStore s) {
    Widget tile(StatsPeriod p) => Expanded(
          child: Card(
            margin: const EdgeInsets.all(3),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Column(children: [
                FittedBox(
                  child: Text(formatCount(s.count(p, id: _id)),
                      key: ValueKey('stats_${p.name}'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 4),
                Text(S.t(_periodKeys[p]!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
          ),
        );
    return Column(children: [
      Row(children: [tile(StatsPeriod.today), tile(StatsPeriod.yesterday)]),
      Row(children: [tile(StatsPeriod.week), tile(StatsPeriod.month), tile(StatsPeriod.year)]),
    ]);
  }

  Widget _chart(TasbeehStore s) {
    final values = s.daily(_days, id: _id);
    return StatsSection(
      title: S.t('tasbeeh_daily'),
      trailing: SegmentedButton<int>(
        key: const ValueKey('stats_days'),
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: [
          ButtonSegment(value: 7, label: Text(S.t('tasbeeh_7'))),
          ButtonSegment(value: 30, label: Text(S.t('tasbeeh_30'))),
        ],
        selected: {_days},
        onSelectionChanged: (v) => setState(() => _days = v.first),
      ),
      child: SizedBox(height: 170, child: DailyBars(values: values)),
    );
  }

  Widget _ranking(TasbeehStore s) {
    final rows = s.ranking(_rank);
    final top = rows.isEmpty ? 1 : rows.first.$2;
    final sum = rows.fold<int>(0, (a, r) => a + r.$2);
    return StatsSection(
      title: S.t('tasbeeh_top'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final p in StatsPeriod.values)
            ChoiceChip(
              key: ValueKey('rank_${p.name}'),
              label: Text(S.t(_periodKeys[p]!)),
              visualDensity: VisualDensity.compact,
              selected: _rank == p,
              onSelected: (_) => setState(() => _rank = p),
            ),
        ]),
        const SizedBox(height: 8),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(S.t('tasbeeh_none'),
                key: const ValueKey('rank_empty'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted)),
          ),
        for (final (d, n) in rows)
          InkWell(
            key: ValueKey('rank_row_${d.id}'),
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _id = d.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  if (d.custom)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 4),
                      child: Icon(Icons.person_rounded, size: 14, color: AppColors.textMuted),
                    ),
                  Expanded(
                      child: Text(dhikrLabel(d),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text(formatCount(n), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 40,
                    child: Text('${(n * 100 / sum).round()}%',
                        textAlign: TextAlign.end, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ),
                ]),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: n / top,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                  color: AppColors.gold,
                  backgroundColor: AppColors.gold.withValues(alpha: 0.12),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// كارت فوق: النهارده كبير، وجنبه الإجمالي والأيام المتتالية وأحسن يوم
class StatsHero extends StatelessWidget {
  final String title;
  final int today, total, streak, best;
  const StatsHero(
      {super.key,
      required this.title,
      required this.today,
      required this.total,
      required this.streak,
      required this.best});

  @override
  Widget build(BuildContext context) {
    Widget fact(String key, IconData icon, String label, int v) => Expanded(
          child: Column(children: [
            Icon(icon, color: AppColors.goldLight, size: 20),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(formatCount(v),
                  key: ValueKey('stats_$key'),
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        gradient: const LinearGradient(
            colors: [AppColors.greenDark, AppColors.green], begin: Alignment.topRight, end: Alignment.bottomLeft),
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: Column(children: [
        Text(title,
            key: const ValueKey('stats_title'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 4),
        Text(S.t('tasbeeh_today'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
        FittedBox(
          child: Text(formatCount(today),
              key: const ValueKey('stats_hero_today'),
              style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 10),
        const Divider(color: Colors.white24, height: 1),
        const SizedBox(height: 12),
        Row(children: [
          fact('total', Icons.all_inclusive_rounded, S.t('tasbeeh_total'), total),
          fact('streak', Icons.local_fire_department_rounded, S.t('tasbeeh_streak'), streak),
          fact('best', Icons.emoji_events_rounded, S.t('tasbeeh_best'), best),
        ]),
      ]),
    );
  }
}

class StatsSection extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;
  const StatsSection({super.key, required this.title, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
            if (trailing != null) trailing!,
          ]),
          const SizedBox(height: 12),
          child,
        ]),
      ),
    );
  }
}

const _arDays = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// أعمدة العدّ يوم بيوم. عمود النهارده دهبي، والأيام بتمشي من القديم للنهارده في اتجاه القراية
class DailyBars extends StatelessWidget {
  final List<int> values;
  const DailyBars({super.key, required this.values});

  @override
  Widget build(BuildContext context) {
    final max = values.fold<int>(0, (a, b) => b > a ? b : a);
    final now = DateTime.now();
    final n = values.length;
    final short = n <= 7;
    return LayoutBuilder(builder: (context, c) {
      return Row(
        key: const ValueKey('stats_bars'),
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < n; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: short ? 4 : 1),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  if (short)
                    FittedBox(
                      child: Text(values[i] == 0 ? '' : formatCount(values[i]),
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  const SizedBox(height: 2),
                  Container(
                    height: max == 0 ? 3 : 3 + (c.maxHeight - 40) * values[i] / max,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(short ? 6 : 2),
                      color: i == n - 1
                          ? AppColors.gold
                          : values[i] == 0
                              ? AppColors.gold.withValues(alpha: 0.12)
                              : AppColors.green.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 16,
                    child: FittedBox(
                      child: Text(
                        _label(now, n - 1 - i, short),
                        style: TextStyle(
                            fontSize: 10,
                            color: i == n - 1 ? AppColors.gold : AppColors.textMuted,
                            fontWeight: i == n - 1 ? FontWeight.w800 : FontWeight.w500),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
        ],
      );
    });
  }

  /// في الأسبوع اسم اليوم، وفي الشهر رقم اليوم كل 5 أيام
  static String _label(DateTime now, int daysAgo, bool short) {
    final d = DateTime(now.year, now.month, now.day - daysAgo);
    if (short) return (S.isAr ? _arDays : _enDays)[d.weekday - 1];
    return daysAgo % 5 == 0 ? '${d.day}' : '';
  }
}
