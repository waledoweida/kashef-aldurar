import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'calculator_screen.dart' show formatMoney, parseAmount;
import 'inheritance.dart';

/// حاسبة المواريث: المستخدم بيختار الورثة وعددهم، ولو كتب التركة بنحسب المبالغ كمان
class InheritanceScreen extends StatefulWidget {
  const InheritanceScreen({super.key});

  @override
  State<InheritanceScreen> createState() => _InheritanceScreenState();
}

/// الترتيب اللي بيظهر بيه الورثة في الشاشة
const _groups = <String, List<Heir>>{
  'inh_group_spouse': [Heir.husband, Heir.wife],
  'inh_group_parents': [Heir.father, Heir.mother, Heir.grandfather, Heir.paternalGrandmother, Heir.maternalGrandmother],
  'inh_group_children': [Heir.son, Heir.daughter, Heir.sonsSon, Heir.sonsDaughter],
  'inh_group_siblings': [
    Heir.fullBrother,
    Heir.fullSister,
    Heir.paternalBrother,
    Heir.paternalSister,
    Heir.maternalSibling,
  ],
};

String heirName(Heir h) => S.t('heir_${h.name}');

class _InheritanceScreenState extends State<InheritanceScreen> {
  final _estate = TextEditingController();
  final _counts = <Heir, int>{};
  InheritanceResult? _result;
  double _estateValue = 0;

  @override
  void dispose() {
    _estate.dispose();
    super.dispose();
  }

  int _max(Heir h) => Heirs.maxCount[h] ?? 20;

  void _set(Heir h, int v) {
    setState(() {
      // الزوج والزوجة مايجتمعوش
      if (v > 0 && h == Heir.husband) _counts.remove(Heir.wife);
      if (v > 0 && h == Heir.wife) _counts.remove(Heir.husband);
      if (v <= 0) {
        _counts.remove(h);
      } else {
        _counts[h] = v.clamp(0, _max(h));
      }
      _result = null;
    });
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    final e = parseAmount(_estate.text);
    setState(() {
      _estateValue = e.isNaN || e < 0 ? 0 : e;
      _result = calculateInheritance(Heirs(Map.of(_counts)));
    });
    Analytics.action('calculator', 'inheritance_calc');
  }

  void _reset() {
    _estate.clear();
    setState(() {
      _counts.clear();
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t('inheritance_title'))),
      body: ListView(
        key: const ValueKey('inh_list'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Card(
            key: const ValueKey('inh_disclaimer'),
            color: AppColors.gold.withValues(alpha: 0.12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.gold),
                const SizedBox(width: 10),
                Expanded(child: Text(S.t('inh_disclaimer'))),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('inh_estate'),
            controller: _estate,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: S.t('inh_estate'),
              helperText: S.t('inh_estate_hint'),
              helperMaxLines: 3,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          for (final g in _groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
              child: Text(S.t(g.key),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Card(
              child: Column(children: [
                for (final h in g.value)
                  _HeirRow(heir: h, count: _counts[h] ?? 0, max: _max(h), onChanged: (v) => _set(h, v)),
              ]),
            ),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('inh_calc'),
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_rounded),
                label: Text(S.t('zakat_calc')),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(key: const ValueKey('inh_reset'), onPressed: _reset, child: Text(S.t('zakat_reset'))),
          ]),
          if (_result != null) ...[
            const SizedBox(height: 16),
            _InheritanceResultView(result: _result!, estate: _estateValue),
          ],
        ],
      ),
    );
  }
}

class _HeirRow extends StatelessWidget {
  final Heir heir;
  final int count;
  final int max;
  final ValueChanged<int> onChanged;
  const _HeirRow({required this.heir, required this.count, required this.max, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final name = heirName(heir);
    if (max == 1) {
      return CheckboxListTile(
        key: ValueKey('heir_${heir.name}'),
        title: Text(name),
        value: count > 0,
        onChanged: (v) => onChanged(v == true ? 1 : 0),
      );
    }
    return ListTile(
      key: ValueKey('heir_${heir.name}'),
      title: Text(name),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          key: ValueKey('heir_${heir.name}_minus'),
          tooltip: S.t('inh_less'),
          onPressed: count > 0 ? () => onChanged(count - 1) : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        SizedBox(
          width: 28,
          child: Text('$count',
              key: ValueKey('heir_${heir.name}_count'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        IconButton(
          key: ValueKey('heir_${heir.name}_plus'),
          tooltip: S.t('inh_more'),
          onPressed: count < max ? () => onChanged(count + 1) : null,
          icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.gold),
        ),
      ]),
    );
  }
}

class _InheritanceResultView extends StatelessWidget {
  final InheritanceResult result;
  final double estate;
  const _InheritanceResultView({required this.result, required this.estate});

  @override
  Widget build(BuildContext context) {
    final r = result;
    if (!r.ok) {
      return Card(
        key: const ValueKey('inh_problem'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(Icons.info_outline_rounded, color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 12),
            Expanded(child: Text(S.t('inh_problem_${r.problem!.name}'))),
          ]),
        ),
      );
    }
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        key: const ValueKey('inh_result'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(S.t('inh_result'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final s in r.shares)
              Padding(
                key: ValueKey('inh_share_${s.heir.name}'),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(s.count > 1 ? '${heirName(s.heir)} (${s.count})' : heirName(s.heir),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    Text('${s.share}',
                        key: ValueKey('inh_frac_${s.heir.name}'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Text('${(s.share.value * 100).toStringAsFixed(2)}%', style: muted),
                  ]),
                  Text(_basisText(s), style: muted),
                  if (estate > 0)
                    Text(
                      s.count > 1
                          ? '${formatMoney(s.share.value * estate)}  •  ${S.t('inh_each')} ${formatMoney(s.perPerson.value * estate)}'
                          : formatMoney(s.share.value * estate),
                      key: ValueKey('inh_amount_${s.heir.name}'),
                    ),
                ]),
              ),
            if (r.awl) _note(context, 'inh_awl', 'inh_note_awl'),
            if (r.radd) _note(context, 'inh_radd', 'inh_note_radd'),
            if (!r.unassigned.isZero)
              _note(context, 'inh_unassigned', 'inh_note_unassigned', extra: ' (${r.unassigned})'),
          ]),
        ),
      ),
      if (r.blocked.isNotEmpty)
        Card(
          key: const ValueKey('inh_blocked'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(S.t('inh_no_share'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final e in r.blocked.entries)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('${heirName(e.key)}: ${S.t('inh_block_${e.value.name}')}',
                      key: ValueKey('inh_blocked_${e.key.name}')),
                ),
            ]),
          ),
        ),
    ]);
  }

  String _basisText(HeirShare s) {
    if (s.fixed && s.residuary) return S.t('inh_fixed_and_residue');
    return S.t(s.residuary ? 'inh_residue' : 'inh_fixed');
  }

  Widget _note(BuildContext context, String key, String text, {String extra = ''}) => Padding(
        key: ValueKey(key),
        padding: const EdgeInsets.only(top: 10),
        child: Text('${S.t(text)}$extra', style: const TextStyle(color: AppColors.gold)),
      );
}
