import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../theme.dart';
import 'tasbeeh_stats_screen.dart';
import 'tasbeeh_store.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  TasbeehStore? _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store ??= AppScope.of(context).tasbeeh;
  }

  @override
  void dispose() {
    final s = _store;
    if (s != null) {
      KashefNative.setTasbeehWidget(
        mine: s.lifetime,
        all: s.today,
        label: S.t('tasbeeh_widget'),
        sub: '${S.t('tasbeeh_total')} ${formatCount(s.lifetime)}',
      );
    }
    super.dispose();
  }

  Future<void> _tap() async {
    final done = await _store!.tap();
    if (done) {
      // آخر الدورة: اهتزاز حقيقي من الهزاز (HapticFeedback بيبقى مقفول في موبايلات كتير)
      KashefNative.vibrate(250);
      Analytics.action('tasbeeh', 'round');
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _openStats() {
    Analytics.action('tasbeeh', 'stats');
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TasbeehStatsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final s = _store!;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('f_tasbeeh')),
        actions: [
          IconButton(
            key: const ValueKey('tasbeeh_stats_open'),
            tooltip: S.t('tasbeeh_stats'),
            icon: const Icon(Icons.insights_rounded),
            onPressed: _openStats,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          key: const ValueKey('tasbeeh_list'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _DhikrPicker(store: s),
            if (s.dhikr.custom) _CustomActions(store: s),
            const SizedBox(height: 16),
            Center(child: _TapRing(store: s, onTap: _tap)),
            const SizedBox(height: 16),
            _TargetPicker(store: s),
            const SizedBox(height: 16),
            _DhikrSummary(store: s),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('tasbeeh_stats_button'),
              onPressed: _openStats,
              icon: const Icon(Icons.insights_rounded),
              label: Text(S.t('tasbeeh_stats')),
            ),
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

String formatCount(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String dhikrLabel(Dhikr d) => S.isAr ? d.ar : d.en;

/// نافذة كتابة ذكر جديد أو تعديل ذكر. بترجّع النص لو المستخدم حفظ
Future<String?> askDhikrText(BuildContext context, TasbeehStore store, {Dhikr? editing}) {
  final ctrl = TextEditingController(text: editing?.ar ?? '');
  String? error;
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: Text(S.t(editing == null ? 'tasbeeh_add_title' : 'tasbeeh_edit')),
        content: TextField(
          key: const ValueKey('tasbeeh_text'),
          controller: ctrl,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          maxLength: maxDhikrLength,
          decoration: InputDecoration(hintText: S.t('tasbeeh_add_hint'), errorText: error),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(S.t('tasbeeh_cancel'))),
          FilledButton(
            key: const ValueKey('tasbeeh_text_save'),
            onPressed: () {
              final p = store.problem(ctrl.text, except: editing?.id);
              if (p != null) {
                setLocal(() => error = S.t(p == 'empty' ? 'tasbeeh_empty_text' : 'tasbeeh_dup'));
                return;
              }
              Navigator.pop(context, ctrl.text);
            },
            child: Text(S.t('tasbeeh_save')),
          ),
        ],
      ),
    ),
  );
}

Future<void> _addDhikr(BuildContext context, TasbeehStore store) async {
  final text = await askDhikrText(context, store);
  if (text == null) return;
  if (await store.addCustom(text) != null) Analytics.action('tasbeeh', 'custom_add');
}

Future<void> _editDhikr(BuildContext context, TasbeehStore store, Dhikr d) async {
  final text = await askDhikrText(context, store, editing: d);
  if (text != null) await store.editCustom(d.id, text);
}

Future<void> _deleteDhikr(BuildContext context, TasbeehStore store, Dhikr d) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(S.t('tasbeeh_delete')),
      content: Text(S.t('tasbeeh_delete_q')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(S.t('tasbeeh_cancel'))),
        FilledButton(
          key: const ValueKey('tasbeeh_delete_ok'),
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () => Navigator.pop(context, true),
          child: Text(S.t('tasbeeh_delete')),
        ),
      ],
    ),
  );
  if (ok == true) {
    await store.removeCustom(d.id);
    Analytics.action('tasbeeh', 'custom_delete');
  }
}

class _DhikrPicker extends StatelessWidget {
  final TasbeehStore store;
  const _DhikrPicker({required this.store});

  @override
  Widget build(BuildContext context) {
    final list = store.all;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        key: const ValueKey('tasbeeh_picker'),
        scrollDirection: Axis.horizontal,
        itemCount: list.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          if (i == list.length) {
            return ActionChip(
              key: const ValueKey('tasbeeh_add'),
              avatar: const Icon(Icons.add_rounded, size: 18, color: AppColors.gold),
              label: Text(S.t('tasbeeh_add')),
              onPressed: () => _addDhikr(context, store),
            );
          }
          final d = list[i];
          final chip = ChoiceChip(
            key: ValueKey('dhikr_${d.id}'),
            avatar: d.custom ? const Icon(Icons.person_rounded, size: 16) : null,
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(dhikrLabel(d), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            selected: d.id == store.dhikrId,
            selectedColor: AppColors.gold.withValues(alpha: 0.25),
            onSelected: (_) {
              store.setDhikr(d.id);
              Analytics.action('tasbeeh', d.custom ? 'dhikr_custom' : 'dhikr_${d.id}');
            },
          );
          if (!d.custom) return chip;
          return GestureDetector(onLongPress: () => _editDhikr(context, store, d), child: chip);
        },
      ),
    );
  }
}

/// تعديل أو مسح الذكر اللي المستخدم ضافه، بيظهر لما يكون هو المختار
class _CustomActions extends StatelessWidget {
  final TasbeehStore store;
  const _CustomActions({required this.store});

  @override
  Widget build(BuildContext context) {
    final d = store.dhikr;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(alignment: WrapAlignment.center, children: [
        TextButton.icon(
          key: const ValueKey('tasbeeh_edit'),
          onPressed: () => _editDhikr(context, store, d),
          icon: const Icon(Icons.edit_rounded, size: 18),
          label: Text(S.t('tasbeeh_edit')),
        ),
        TextButton.icon(
          key: const ValueKey('tasbeeh_delete'),
          onPressed: () => _deleteDhikr(context, store, d),
          style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
          icon: const Icon(Icons.delete_outline_rounded, size: 18),
          label: Text(S.t('tasbeeh_delete')),
        ),
      ]),
    );
  }
}

/// الدايرة الكبيرة: الضغط في أي حتة فيها بيسبّح، والحلقة الدهبي بتكمل مع الهدف
class _TapRing extends StatelessWidget {
  final TasbeehStore store;
  final VoidCallback onTap;
  const _TapRing({required this.store, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final size = math.min(MediaQuery.sizeOf(context).width - 64, 300.0);
    final progress = store.target > 0 ? store.round / store.target : 0.0;
    final text = dhikrLabel(store.dhikr);
    return Semantics(
      button: true,
      label: S.t('tasbeeh_tap'),
      child: GestureDetector(
        key: const ValueKey('tasbeeh_tap'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 12,
                color: AppColors.gold,
                backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                strokeCap: StrokeCap.round,
              ),
            ),
            Container(
              width: size - 40,
              height: size - 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [AppColors.green, AppColors.greenDark]),
                boxShadow: [
                  BoxShadow(color: AppColors.green.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))
                ],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Text(text,
                      key: const ValueKey('tasbeeh_current'),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.goldLight,
                          fontSize: text.length > 40 ? 14 : 18,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text('${store.round}',
                    key: const ValueKey('round_count'),
                    style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.w900)),
                if (store.target > 0) Text('/ ${store.target}', style: const TextStyle(color: Colors.white60)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _TargetPicker extends StatelessWidget {
  final TasbeehStore store;
  const _TargetPicker({required this.store});

  @override
  Widget build(BuildContext context) {
    // Wrap بدل Row: في الموبايلات الضيقة أو الخط الكبير الاختيارات بتنزل سطر جديد بدل ما تتقص
    return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final t in tasbeehTargets)
            ChoiceChip(
              label: Text(t == 0 ? '∞' : '$t'),
              selected: store.target == t,
              onSelected: (_) => store.setTarget(t),
            ),
          IconButton(
            tooltip: S.t('tasbeeh_reset'),
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: store.resetRound,
          ),
        ]);
  }
}

/// عدّ الذكر المختار لوحده: النهارده وامبارح وآخر أسبوع ومن الأول
class _DhikrSummary extends StatelessWidget {
  final TasbeehStore store;
  const _DhikrSummary({required this.store});

  @override
  Widget build(BuildContext context) {
    final id = store.dhikrId;
    Widget cell(String key, String label, int v) => Expanded(
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Column(children: [
                FittedBox(
                  child: Text(formatCount(v),
                      key: ValueKey('summary_$key'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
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
      cell('today', S.t('tasbeeh_today'), store.count(StatsPeriod.today, id: id)),
      cell('yesterday', S.t('tasbeeh_yesterday'), store.count(StatsPeriod.yesterday, id: id)),
      cell('week', S.t('tasbeeh_week'), store.count(StatsPeriod.week, id: id)),
      cell('total', S.t('tasbeeh_total'), store.perDhikr(id)),
    ]);
  }
}
