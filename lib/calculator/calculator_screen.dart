import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'inheritance_screen.dart';
import 'zakat.dart';

/// الحاسبة الشرعية: زكاة المال، ومنها بنفتح حاسبة المواريث
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

/// بيقرا الأرقام العربي (٠١٢) والفاصلة العشرية العربي، ويشيل فواصل الآلاف
double parseAmount(String raw) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final ch in raw.trim().split('')) {
    final a = arabic.indexOf(ch), p = persian.indexOf(ch);
    if (a >= 0) {
      b.write(a);
    } else if (p >= 0) {
      b.write(p);
    } else if (ch == '٫') {
      b.write('.');
    } else if (ch == ',' || ch == '٬' || ch == ' ') {
      continue;
    } else {
      b.write(ch);
    }
  }
  final s = b.toString();
  if (s.isEmpty) return 0;
  return double.tryParse(s) ?? double.nan;
}

/// 12,345.5 بحد أقصى رقمين بعد العلامة
String formatMoney(double v) {
  final fixed = v.toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts[0];
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  final frac = parts[1].replaceAll(RegExp(r'0+$'), '');
  return frac.isEmpty ? b.toString() : '$b.$frac';
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const _goldKey = 'zakat_gold_price', _silverKey = 'zakat_silver_price', _basisKey = 'zakat_basis';

  final _cash = TextEditingController();
  final _gold = TextEditingController();
  final _silver = TextEditingController();
  final _trade = TextEditingController();
  final _goldPrice = TextEditingController();
  final _silverPrice = TextEditingController();
  int _karat = 24;
  NisabBasis _basis = NisabBasis.gold;
  ZakatResult? _result;
  SharedPreferences? _prefs;
  double _suggestedGold = 0, _suggestedSilver = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefs != null) return;
    final state = AppScope.of(context);
    _prefs = state.prefs;
    _suggestedGold = state.remote.goldPrice;
    _suggestedSilver = state.remote.silverPrice;
    // الأسعار اللي المستخدم كتبها قبل كده بتفضل، ولو مفيش بنقترح سعر لوحة التحكم
    final g = _prefs!.getDouble(_goldKey) ?? _suggestedGold;
    final s = _prefs!.getDouble(_silverKey) ?? _suggestedSilver;
    if (g > 0) _goldPrice.text = formatMoney(g);
    if (s > 0) _silverPrice.text = formatMoney(s);
    _basis = _prefs!.getString(_basisKey) == 'silver' ? NisabBasis.silver : NisabBasis.gold;
  }

  @override
  void dispose() {
    for (final c in [_cash, _gold, _silver, _trade, _goldPrice, _silverPrice]) {
      c.dispose();
    }
    super.dispose();
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    final input = ZakatInput(
      cash: parseAmount(_cash.text),
      goldGrams: parseAmount(_gold.text),
      goldKarat: _karat,
      silverGrams: parseAmount(_silver.text),
      tradeGoods: parseAmount(_trade.text),
      goldPrice: parseAmount(_goldPrice.text),
      silverPrice: parseAmount(_silverPrice.text),
      basis: _basis,
    );
    final r = calculateZakat(input);
    setState(() => _result = r);
    if (r.ok) {
      if (input.goldPrice > 0) _prefs?.setDouble(_goldKey, input.goldPrice);
      if (input.silverPrice > 0) _prefs?.setDouble(_silverKey, input.silverPrice);
      _prefs?.setString(_basisKey, _basis.name);
      Analytics.action('calculator', 'zakat_calc');
    }
  }

  void _reset() {
    for (final c in [_cash, _gold, _silver, _trade]) {
      c.clear();
    }
    setState(() => _result = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_calculator'))),
      body: ListView(
        key: const ValueKey('calc_list'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _Section(title: S.t('zakat_title'), subtitle: S.t('zakat_intro'), children: [
            _AmountField(controller: _cash, label: S.t('zakat_cash'), fieldKey: 'zakat_cash'),
            _AmountField(controller: _trade, label: S.t('zakat_trade'), fieldKey: 'zakat_trade'),
            _AmountField(controller: _gold, label: S.t('zakat_gold_grams'), fieldKey: 'zakat_gold'),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(S.t('zakat_karat')),
                for (final k in goldKarats)
                  ChoiceChip(
                    key: ValueKey('karat_$k'),
                    label: Text('$k'),
                    selected: _karat == k,
                    selectedColor: AppColors.gold.withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => _karat = k),
                  ),
              ]),
            ),
            _AmountField(controller: _silver, label: S.t('zakat_silver_grams'), fieldKey: 'zakat_silver'),
          ]),
          const SizedBox(height: 12),
          _Section(title: S.t('zakat_prices'), subtitle: S.t('zakat_prices_hint'), children: [
            _AmountField(
              controller: _goldPrice,
              label: S.t('zakat_gold_price'),
              fieldKey: 'zakat_gold_price',
              helper: _suggestedGold > 0 ? '${S.t('zakat_suggested')} ${formatMoney(_suggestedGold)}' : null,
            ),
            _AmountField(
              controller: _silverPrice,
              label: S.t('zakat_silver_price'),
              fieldKey: 'zakat_silver_price',
              helper: _suggestedSilver > 0 ? '${S.t('zakat_suggested')} ${formatMoney(_suggestedSilver)}' : null,
            ),
            Text(S.t('zakat_basis')),
            const SizedBox(height: 8),
            SegmentedButton<NisabBasis>(
              key: const ValueKey('zakat_basis'),
              segments: [
                ButtonSegment(value: NisabBasis.gold, label: Text(S.t('zakat_basis_gold'))),
                ButtonSegment(value: NisabBasis.silver, label: Text(S.t('zakat_basis_silver'))),
              ],
              selected: {_basis},
              onSelectionChanged: (s) => setState(() => _basis = s.first),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('zakat_calc'),
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_rounded),
                label: Text(S.t('zakat_calc')),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(key: const ValueKey('zakat_reset'), onPressed: _reset, child: Text(S.t('zakat_reset'))),
          ]),
          if (_result != null) ...[
            const SizedBox(height: 16),
            _ResultCard(result: _result!, basis: _basis),
          ],
          const SizedBox(height: 16),
          Text(S.t('zakat_notes'), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              key: const ValueKey('inheritance_open'),
              leading: const Icon(Icons.account_tree_rounded, color: AppColors.gold),
              title: Text(S.t('inheritance_title')),
              subtitle: Text(S.t('inheritance_sub')),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: () {
                Analytics.action('calculator', 'inheritance_open');
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InheritanceScreen()));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  const _Section({required this.title, required this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 12),
          ...children,
        ]),
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String fieldKey;
  final String? helper;
  const _AmountField({required this.controller, required this.label, required this.fieldKey, this.helper});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: ValueKey(fieldKey),
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          isDense: true,
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final ZakatResult result;
  final NisabBasis basis;
  const _ResultCard({required this.result, required this.basis});

  @override
  Widget build(BuildContext context) {
    final r = result;
    if (!r.ok) {
      final key = switch (r.problem!) {
        ZakatProblem.missingBasisPrice =>
          basis == NisabBasis.gold ? 'zakat_need_gold_price' : 'zakat_need_silver_price',
        ZakatProblem.missingMetalPrice => 'zakat_need_metal_price',
        ZakatProblem.invalid => 'zakat_invalid',
      };
      return Card(
        key: const ValueKey('zakat_problem'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(Icons.info_outline_rounded, color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 12),
            Expanded(child: Text(S.t(key))),
          ]),
        ),
      );
    }
    final due = r.reachesNisab;
    return Container(
      key: const ValueKey('zakat_result'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        gradient: const LinearGradient(
            colors: [AppColors.greenDark, AppColors.green], begin: Alignment.topRight, end: Alignment.bottomLeft),
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: Column(children: [
        Text(S.t(due ? 'zakat_due' : 'zakat_not_due'),
            textAlign: TextAlign.center, style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700)),
        if (due) ...[
          const SizedBox(height: 6),
          FittedBox(
            child: Text(formatMoney(r.zakat),
                key: const ValueKey('zakat_amount'),
                style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
          ),
        ],
        const SizedBox(height: 10),
        _line(S.t('zakat_total'), formatMoney(r.total)),
        _line(S.t('zakat_nisab'), formatMoney(r.nisab)),
      ]),
    );
  }

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white70))),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ]),
      );
}
