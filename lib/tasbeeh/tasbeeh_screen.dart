import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../theme.dart';
import 'tasbeeh_store.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  TasbeehStore? _store;
  Timer? _flushTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_store != null) return;
    _store = AppScope.of(context).tasbeeh;
    _store!.listenGlobal();
    _store!.flush();
    // كل 20 ثانية بنبعت المعلّق: كفاية عشان العدّاد العام يبان حي، ومش كتير على البطارية
    _flushTimer = Timer.periodic(const Duration(seconds: 20), (_) => _store?.flush());
  }

  @override
  void dispose() {
    _flushTimer?.cancel();
    _store?.flush();
    _store?.stopListening();
    final s = _store;
    if (s != null) {
      KashefNative.setTasbeehWidget(mine: s.lifetime, all: s.globalTotal + s.pendingTotal, label: S.t('f_tasbeeh'));
    }
    super.dispose();
  }

  Future<void> _tap() async {
    final s = _store!;
    final done = await s.tap();
    if (done) {
      HapticFeedback.heavyImpact();
      Analytics.action('tasbeeh', 'round');
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _store!;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_tasbeeh'))),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _GlobalCard(store: s),
            const SizedBox(height: 16),
            _DhikrPicker(store: s),
            const SizedBox(height: 20),
            Center(child: _TapRing(store: s, onTap: _tap)),
            const SizedBox(height: 16),
            _TargetPicker(store: s),
            const SizedBox(height: 16),
            _StatsRow(store: s),
            if (s.pendingTotal > 0 && s.firebaseReady) ...[
              const SizedBox(height: 12),
              Text(S.t('tasbeeh_offline'),
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ],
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

/// العدّاد العام وتقدّمه ناحية هدف المليون (الهدف بيتغيّر من لوحة التحكم)
class _GlobalCard extends StatelessWidget {
  final TasbeehStore store;
  const _GlobalCard({required this.store});

  @override
  Widget build(BuildContext context) {
    // تسبيحاتي اللي لسه ما اتبعتتش بتتحسب في الرقم اللي قدامي عشان أحس إن ضغطتي اتحسبت فورًا
    final total = store.globalTotal + store.pendingTotal;
    final progress = store.goal > 0 ? (total % store.goal) / store.goal : 0.0;
    final laps = store.goal > 0 ? total ~/ store.goal : 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        gradient: const LinearGradient(colors: [AppColors.greenDark, AppColors.green], begin: Alignment.topRight, end: Alignment.bottomLeft),
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: Column(children: [
        Text(S.t('tasbeeh_all'), style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        FittedBox(
          child: Text(formatCount(total),
              key: const ValueKey('global_total'),
              style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          color: AppColors.gold,
          backgroundColor: Colors.white24,
        ),
        const SizedBox(height: 6),
        Text(
          '${S.t('tasbeeh_goal')} ${formatCount(store.goal)}${laps > 0 ? ' • ${S.t('tasbeeh_laps')} $laps' : ''}',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ]),
    );
  }
}

class _DhikrPicker extends StatelessWidget {
  final TasbeehStore store;
  const _DhikrPicker({required this.store});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tasbeehList.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final d = tasbeehList[i];
          final selected = d.id == store.dhikrId;
          return ChoiceChip(
            label: Text(S.isAr ? d.ar : d.en),
            selected: selected,
            selectedColor: AppColors.gold.withValues(alpha: 0.25),
            onSelected: (_) {
              store.setDhikr(d.id);
              Analytics.action('tasbeeh', 'dhikr_${d.id}');
            },
          );
        },
      ),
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
                boxShadow: [BoxShadow(color: AppColors.green.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(S.isAr ? store.dhikr.ar : store.dhikr.en,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.goldLight, fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text('${store.round}',
                    key: const ValueKey('round_count'),
                    style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.w900)),
                if (store.target > 0)
                  Text('/ ${store.target}', style: const TextStyle(color: Colors.white60)),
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
    return Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
      for (final t in tasbeehTargets)
        Padding(
          padding: EdgeInsets.zero,
          child: ChoiceChip(
            label: Text(t == 0 ? '∞' : '$t'),
            selected: store.target == t,
            onSelected: (_) => store.setTarget(t),
          ),
        ),
      IconButton(
        tooltip: S.t('tasbeeh_reset'),
        icon: const Icon(Icons.restart_alt_rounded),
        onPressed: store.resetRound,
      ),
    ]);
  }
}

class _StatsRow extends StatelessWidget {
  final TasbeehStore store;
  const _StatsRow({required this.store});

  @override
  Widget build(BuildContext context) {
    Widget cell(String key, int v) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(children: [
                Text(formatCount(v), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(S.t(key), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
          ),
        );
    return Row(children: [
      cell('tasbeeh_today', store.today),
      cell('tasbeeh_rounds', store.rounds),
      cell('tasbeeh_mine', store.lifetime),
    ]);
  }
}
