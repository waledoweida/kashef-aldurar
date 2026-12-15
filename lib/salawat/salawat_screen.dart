import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../content/content_widgets.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../tasbeeh/tasbeeh_screen.dart' show formatCount;
import '../theme.dart';
import 'salawat_reminder_tile.dart';
import 'salawat_stats_screen.dart';
import 'salawat_store.dart';

const _monthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر'
];
const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December'
];

/// سطر ميعاد إكمال المليون. بنقول الشهر والسنة بدل «بعد 2,727,243 يوم» اللي مالهاش معنى،
/// ولو الميعاد أبعد من 30 سنة بنقول بدلها كام صلاة في اليوم تخلّص المليون في سنة.
String? salawatEtaText(SalawatStore s, DateTime now) {
  final days = s.daysToGoal();
  if (days == null) return null;
  if (days > 30 * 365) return S.t('salawat_eta_far').replaceFirst('{n}', formatCount(s.perDayForYear));
  final d = DateTime(now.year, now.month, now.day + days);
  final month = (S.isAr ? _monthsAr : _monthsEn)[d.month - 1];
  return S.t('salawat_eta').replaceFirst('{date}', '$month ${d.year}');
}

/// مليونية الصلاة على النبي ﷺ: تحدّي شخصي للوصول لمليون صلاة. زرار كبير في النص،
/// هدف يومي، ومحطات في الطريق، وإحصائيات، وتذكير يومي، وفضل الصلاة من حصن المسلم.
class SalawatScreen extends StatefulWidget {
  const SalawatScreen({super.key});

  @override
  State<SalawatScreen> createState() => _SalawatScreenState();
}

class _SalawatScreenState extends State<SalawatScreen> {
  SalawatStore? _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store ??= AppScope.of(context).salawat;
  }

  Future<void> _tap() async {
    final s = _store!;
    final goalBefore = s.today >= s.dailyTarget;
    final milestone = await s.tap();
    final goalNow = !goalBefore && s.today >= s.dailyTarget;
    if (s.sound) SystemSound.play(SystemSoundType.click);
    // الهزاز نفسه مش HapticFeedback: ده بيعتمد على «اهتزاز اللمس» في إعدادات الموبايل،
    // وفي موبايلات كتير (منها شاومي) بيبقى مقفول، فاختيار الاهتزاز في التطبيق كان مالوش أثر
    if (s.vibrate) KashefNative.vibrate(milestone != null || goalNow ? 250 : 40);
    if (!mounted) return;
    if (milestone != null) {
      Analytics.action('salawat', 'milestone_$milestone');
      _celebrate(milestone);
    } else if (goalNow) {
      Analytics.action('salawat', 'daily_goal');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          key: const ValueKey('salawat_goal_done'),
          content: Text(S.t('salawat_goal_done')),
        ));
    }
  }

  void _celebrate(int milestone) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('salawat_milestone'),
        icon: const Icon(Icons.emoji_events_rounded, color: AppColors.gold, size: 48),
        title: Text(formatCount(milestone), textAlign: TextAlign.center),
        content: Text(S.t('salawat_milestone_body'), textAlign: TextAlign.center),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(S.t('salawat_continue'))),
        ],
      ),
    );
  }

  void _openStats() {
    Analytics.action('salawat', 'stats');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalawatStatsScreen()));
  }

  void _openVirtue() {
    Analytics.action('salawat', 'virtue');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalawatVirtueScreen()));
  }

  void _openSettings() {
    Analytics.action('salawat', 'settings');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _SettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _store!;
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(S.t('f_salawat'))),
        actions: [
          IconButton(
            key: const ValueKey('salawat_settings_open'),
            tooltip: S.t('salawat_settings'),
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openSettings,
          ),
          IconButton(
            key: const ValueKey('salawat_stats_open'),
            tooltip: S.t('tasbeeh_stats'),
            icon: const Icon(Icons.insights_rounded),
            onPressed: _openStats,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          key: const ValueKey('salawat_list'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _MillionCard(store: s),
            const SizedBox(height: 20),
            Center(child: _TapButton(store: s, onTap: _tap)),
            const SizedBox(height: 20),
            _Summary(store: s),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('salawat_stats_button'),
                  onPressed: _openStats,
                  icon: const Icon(Icons.insights_rounded),
                  label: Text(S.t('tasbeeh_stats')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('salawat_virtue_button'),
                  onPressed: _openVirtue,
                  icon: const Icon(Icons.auto_stories_rounded),
                  label: Text(S.t('salawat_virtue'), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Flexible(
                child: Text(S.t('tasbeeh_private'),
                    textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// كارت الطريق للمليون: العدّ كله، والنسبة، والباقي، ولو كمّل مليون قبل كده بيظهر كام مرة
class _MillionCard extends StatelessWidget {
  final SalawatStore store;
  const _MillionCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store;
    final pct = s.progress * 100;
    // أول الطريق النسبة صغيرة قوي، فبنزوّد الكسور بدل ما تفضل «0.00%» والعدّ ماشي
    final pctText = pct == 0
        ? '0'
        : pct < 0.01
            ? math.max(pct, 0.001).toStringAsFixed(3)
            : (pct < 1 ? pct.toStringAsFixed(2) : pct.toStringAsFixed(1));
    final eta = salawatEtaText(s, s.clock());
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        gradient: const LinearGradient(
            colors: [AppColors.greenDark, AppColors.green], begin: Alignment.topRight, end: Alignment.bottomLeft),
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(S.t('salawat_road'),
                style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          if (s.millions > 0)
            Container(
              key: const ValueKey('salawat_millions'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(20)),
              child: Text('${S.t('salawat_millions_done')} ${s.millions}',
                  style: const TextStyle(color: AppColors.greenDark, fontWeight: FontWeight.w800, fontSize: 12)),
            ),
        ]),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Flexible(
            child: FittedBox(
              child: Text(formatCount(s.inCurrent),
                  key: const ValueKey('salawat_total'),
                  style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('/ ${formatCount(salawatGoal)}', style: const TextStyle(color: Colors.white60, fontSize: 13)),
          ),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            key: const ValueKey('salawat_progress'),
            // شريط بيبان حتى في الأول عشان المستخدم يشوف إنه بدأ
            value: s.inCurrent == 0 ? 0 : math.max(s.progress, 0.01),
            minHeight: 10,
            color: AppColors.gold,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text('$pctText%',
              key: const ValueKey('salawat_percent'),
              style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w800)),
          const Spacer(),
          Flexible(
            child: Text('${S.t('salawat_remaining')} ${formatCount(s.remaining)}',
                key: const ValueKey('salawat_remaining'),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ]),
        const SizedBox(height: 10),
        _Milestones(store: s),
        if (eta != null) ...[
          const SizedBox(height: 10),
          Text(eta,
              key: const ValueKey('salawat_eta'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ]),
    );
  }
}

/// محطات الطريق: اللي وصلها دهبي، واللي جاية باهتة
class _Milestones extends StatelessWidget {
  final SalawatStore store;
  const _Milestones({required this.store});

  static String _short(int n) => n >= salawatGoal
      ? (S.isAr ? 'مليون' : '1M')
      : n >= 1000
          ? '${n ~/ 1000}${S.isAr ? ' ألف' : 'K'}'
          : '$n';

  @override
  Widget build(BuildContext context) {
    final current = store.inCurrent;
    return Row(
      key: const ValueKey('salawat_milestones'),
      children: [
        for (final m in salawatMilestones)
          Expanded(
            child: Column(children: [
              Icon(
                current >= m ? Icons.star_rounded : Icons.star_border_rounded,
                size: 18,
                color: current >= m ? AppColors.gold : Colors.white38,
              ),
              FittedBox(
                child: Text(_short(m),
                    style: TextStyle(
                        color: current >= m ? AppColors.goldLight : Colors.white54,
                        fontSize: 10,
                        fontWeight: current >= m ? FontWeight.w800 : FontWeight.w500)),
              ),
            ]),
          ),
      ],
    );
  }
}

/// الزرار الكبير: الضغط في أي حتة فيه بيعدّ صلاة. من غير حلقة حواليه (صاحب التطبيق طلب شيلها)،
/// والتقدّم مع الهدف اليومي ظاهر في السطر اللي تحت العدد
class _TapButton extends StatelessWidget {
  final SalawatStore store;
  final VoidCallback onTap;
  const _TapButton({required this.store, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final size = math.min(MediaQuery.sizeOf(context).width - 64, 300.0);
    final target = store.dailyTarget;
    final today = store.today;
    final text = store.form.text;
    final long = text.length > 40;
    return Semantics(
      button: true,
      label: S.t('salawat_tap'),
      child: GestureDetector(
        key: const ValueKey('salawat_tap'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(alignment: Alignment.center, children: [
            Container(
              width: size - 16,
              height: size - 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [AppColors.green, AppColors.greenDark]),
                boxShadow: [
                  BoxShadow(color: AppColors.green.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))
                ],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: long ? 30 : 24),
                  child: Text(text,
                      key: const ValueKey('salawat_form_text'),
                      textAlign: TextAlign.center,
                      maxLines: long ? 6 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.goldLight,
                          fontSize: long ? 10.5 : 18,
                          height: long ? 1.5 : 1.3,
                          fontWeight: FontWeight.w700)),
                ),
                SizedBox(height: long ? 2 : 6),
                FittedBox(
                  child: Text(formatCount(today),
                      key: const ValueKey('salawat_today'),
                      style: TextStyle(color: Colors.white, fontSize: long ? 40 : 52, fontWeight: FontWeight.w900)),
                ),
                Text('${S.t('salawat_goal_of')} ${formatCount(target)}',
                    key: const ValueKey('salawat_goal'), style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// النهارده وامبارح والشهر ده والشهر اللي فات
class _Summary extends StatelessWidget {
  final SalawatStore store;
  const _Summary({required this.store});

  @override
  Widget build(BuildContext context) {
    Widget cell(String key, String label, int v) => Expanded(
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Column(children: [
                FittedBox(
                  child: Text(formatCount(v),
                      key: ValueKey('salawat_sum_$key'),
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 4),
                Text(label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ]),
            ),
          ),
        );
    return Row(children: [
      cell('today', S.t('tasbeeh_today'), store.today),
      cell('yesterday', S.t('tasbeeh_yesterday'), store.yesterday),
      cell('month', S.t('salawat_this_month'), store.thisMonth),
      cell('last_month', S.t('salawat_last_month'), store.lastMonth),
    ]);
  }
}

/// الإعدادات: الصيغة، والهدف اليومي، والصوت والاهتزاز، والتذكير
class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  /// «حدد هدفك»: المستخدم يكتب أي عدد في اليوم من 1 لـ [salawatMaxDailyTarget]
  Future<void> _customGoal(BuildContext context, SalawatStore s) async {
    final v = await showDialog<int>(context: context, builder: (_) => _CustomGoalDialog(initial: s.dailyTarget));
    if (v == null) return;
    await s.setDailyTarget(v);
    Analytics.action('salawat', 'target_custom');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.salawat;
    final prayer = app.prayer;
    return ListenableBuilder(
      listenable: Listenable.merge([s, prayer]),
      builder: (context, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(S.t('salawat_form'), style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final f in salawatForms)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ChoiceChip(
                    key: ValueKey('salawat_form_${f.id}'),
                    label: Text(f.text, style: const TextStyle(height: 1.5)),
                    selected: s.form.id == f.id,
                    selectedColor: AppColors.gold.withValues(alpha: 0.25),
                    onSelected: (_) {
                      s.setForm(f.id);
                      Analytics.action('salawat', 'form_${f.id}');
                    },
                  ),
                ),
              const SizedBox(height: 10),
              Text(S.t('salawat_daily_goal'), style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final t in salawatDailyTargets)
                  ChoiceChip(
                    key: ValueKey('salawat_target_$t'),
                    label: Text(formatCount(t)),
                    selected: s.dailyTarget == t,
                    onSelected: (_) => s.setDailyTarget(t),
                  ),
                // أي رقم تاني: لو مختار رقم خاص بيظهر هو نفسه، ولو لأ «حدد هدفك»
                ChoiceChip(
                  key: const ValueKey('salawat_target_custom'),
                  avatar: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(salawatDailyTargets.contains(s.dailyTarget)
                      ? S.t('salawat_custom_goal')
                      : formatCount(s.dailyTarget)),
                  selected: !salawatDailyTargets.contains(s.dailyTarget),
                  onSelected: (_) => _customGoal(context, s),
                ),
              ]),
              const SizedBox(height: 6),
              SwitchListTile(
                key: const ValueKey('salawat_sound'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.volume_up_rounded),
                title: Text(S.t('salawat_sound')),
                value: s.sound,
                onChanged: s.setSound,
              ),
              SwitchListTile(
                key: const ValueKey('salawat_vibrate'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.vibration_rounded),
                title: Text(S.t('salawat_vibrate')),
                value: s.vibrate,
                onChanged: s.setVibrate,
              ),
              SalawatReminderTile(prayer: prayer, contentPadding: EdgeInsets.zero),
            ]),
          ),
        );
      },
    );
  }
}

/// فضل الصلاة على النبي ﷺ: الباب 107 من حصن المسلم وصيغ الصلاة من الباب 23، بالنص والتخريج زي ما هم في الكتاب
class SalawatVirtueScreen extends StatelessWidget {
  const SalawatVirtueScreen({super.key});

  static const sectionIds = ['107', '23'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t('salawat_virtue'))),
      body: ContentLoader(
        bookId: 'hisn',
        builder: (context, book) {
          final sections = [
            for (final id in sectionIds) ...book.sections.where((s) => s.id == id),
          ];
          return ListView(
            key: const ValueKey('salawat_virtue_list'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              for (final sec in sections) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                  child: Text(sec.title,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.gold)),
                ),
                for (final item in sec.items) ContentItemCard(bookId: 'hisn', item: item),
              ],
              SourceFooter(book: book),
            ],
          );
        },
      ),
    );
  }
}

class _CustomGoalDialog extends StatefulWidget {
  final int initial;
  const _CustomGoalDialog({required this.initial});

  @override
  State<_CustomGoalDialog> createState() => _CustomGoalDialogState();
}

class _CustomGoalDialogState extends State<_CustomGoalDialog> {
  late final _c =
      TextEditingController(text: salawatDailyTargets.contains(widget.initial) ? '' : widget.initial.toString());
  bool _bad = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// بيقبل الأرقام العربي (٠١٢) والإنجليزي
  int? get _value {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final t = _c.text.trim().split('').map((ch) {
      final i = ar.indexOf(ch);
      return i >= 0 ? '$i' : ch;
    }).join();
    return int.tryParse(t);
  }

  void _save() {
    final v = _value;
    if (v == null || v < 1 || v > salawatMaxDailyTarget) {
      setState(() => _bad = true);
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.t('salawat_custom_goal')),
      content: TextField(
        key: const ValueKey('salawat_custom_input'),
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩]')), LengthLimitingTextInputFormatter(6)],
        decoration: InputDecoration(
          hintText: S.t('salawat_custom_goal_hint'),
          errorText: _bad ? S.t('salawat_custom_goal_range') : null,
        ),
        onChanged: (_) {
          if (_bad) setState(() => _bad = false);
        },
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(S.t('tasbeeh_cancel'))),
        FilledButton(key: const ValueKey('salawat_custom_save'), onPressed: _save, child: Text(S.t('save'))),
      ],
    );
  }
}
