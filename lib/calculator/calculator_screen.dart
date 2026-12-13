import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'inheritance_screen.dart';
import 'metal_prices.dart';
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

class _GoldRow {
  int karat;
  final grams = TextEditingController();
  _GoldRow(this.karat);
}

enum _PriceState { idle, loading, auto, manual, failed }

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const _goldKey = 'zakat_gold_price',
      _silverKey = 'zakat_silver_price',
      _basisKey = 'zakat_basis',
      _currencyKey = 'zakat_currency',
      _autoKey = 'zakat_auto_prices';

  final _cash = TextEditingController();
  final _silver = TextEditingController();
  final _trade = TextEditingController();
  final _goldPrice = TextEditingController();
  final _silverPrice = TextEditingController();
  final List<_GoldRow> _rows = [_GoldRow(24)];

  /// سعر جرام كل عيار غير 24 لو المستخدم كتبه. فاضي = محسوب من عيار 24.
  final Map<int, TextEditingController> _karatPrice = {};
  NisabBasis _basis = NisabBasis.gold;
  ZakatResult? _result;
  SharedPreferences? _prefs;
  double _suggestedGold = 0, _suggestedSilver = 0;
  String _currency = 'egp';
  bool _auto = true;
  _PriceState _priceState = _PriceState.idle;
  String _priceDate = '';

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
    _currency = _prefs!.getString(_currencyKey) ??
        currencyForCountry(WidgetsBinding.instance.platformDispatcher.locale.countryCode);
    if (!zakatCurrencies.containsKey(_currency)) _currency = 'egp';
    _auto = _prefs!.getBool(_autoKey) ?? true;
    _priceState = _auto ? _PriceState.idle : _PriceState.manual;
    if (_auto) _fetchPrices(initial: true);
  }

  @override
  void dispose() {
    for (final c in [_cash, _silver, _trade, _goldPrice, _silverPrice, ..._karatPrice.values]) {
      c.dispose();
    }
    for (final r in _rows) {
      r.grams.dispose();
    }
    super.dispose();
  }

  /// بيجيب سعر السوق بالعملة المختارة ويحطه في خانات السعر
  Future<void> _fetchPrices({bool initial = false}) async {
    // أول مرة بتتنادي من didChangeDependencies قبل البناء، فمن غير setState
    if (initial) {
      _priceState = _PriceState.loading;
    } else {
      setState(() => _priceState = _PriceState.loading);
    }
    final currency = _currency;
    final p = await MetalPriceService.fetcher(currency);
    if (!mounted || currency != _currency) return;
    if (p == null) {
      setState(() => _priceState = _PriceState.failed);
      return;
    }
    setState(() {
      _goldPrice.text = formatMoney(p.gold24);
      _silverPrice.text = formatMoney(p.silver);
      for (final c in _karatPrice.values) {
        c.clear(); // أسعار العيارات التانية ترجع محسوبة من السعر الجديد
      }
      _auto = true;
      _priceDate = p.date;
      _priceState = _PriceState.auto;
    });
    _prefs?.setBool(_autoKey, true);
  }

  /// المستخدم عدّل سعر بإيده: مانغيّرهوش أوتوماتيك المرة الجاية
  void _priceEdited(String _) {
    if (_auto) {
      _auto = false;
      _prefs?.setBool(_autoKey, false);
    }
    setState(() => _priceState = _PriceState.manual);
  }

  void _setCurrency(String c) {
    if (c == _currency) return;
    setState(() => _currency = c);
    _prefs?.setString(_currencyKey, c);
    _fetchPrices();
  }

  TextEditingController _priceCtl(int karat) => _karatPrice.putIfAbsent(karat, TextEditingController.new);

  List<int> get _usedKarats => [for (final r in _rows) r.karat];

  void _addRow() {
    final free = goldKarats.where((k) => !_usedKarats.contains(k));
    if (free.isEmpty) return;
    setState(() => _rows.add(_GoldRow(free.first)));
  }

  void _removeRow(int i) {
    final r = _rows.removeAt(i);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => r.grams.dispose());
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    final used = _usedKarats.where((k) => k != 24).toSet();
    final input = ZakatInput(
      cash: parseAmount(_cash.text),
      gold: [for (final r in _rows) GoldHolding(r.karat, parseAmount(r.grams.text))],
      silverGrams: parseAmount(_silver.text),
      tradeGoods: parseAmount(_trade.text),
      goldPrice: parseAmount(_goldPrice.text),
      silverPrice: parseAmount(_silverPrice.text),
      karatPrices: {for (final k in used) k: parseAmount(_karatPrice[k]?.text ?? '')},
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
    for (final c in [_cash, _silver, _trade]) {
      c.clear();
    }
    for (final r in _rows.skip(1)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => r.grams.dispose());
    }
    setState(() {
      _rows.removeRange(1, _rows.length);
      _rows.first.grams.clear();
      _result = null;
    });
  }

  String _currencyName(String c) {
    final n = zakatCurrencies[c]!;
    return S.lang == 'ar' ? n.$1 : n.$2;
  }

  Widget _goldRow(int i) {
    final row = _rows[i];
    final others = [
      for (var j = 0; j < _rows.length; j++)
        if (j != i) _rows[j].karat
    ];
    return Padding(
      // المفتاح بيمشي مع السطر نفسه، فلو اتشال سطر من النص العيارات اللي بعده ماتتلخبطش
      key: ObjectKey(row),
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 104,
          child: DropdownButtonFormField<int>(
            key: ValueKey('gold_karat_$i'),
            initialValue: row.karat,
            isDense: true,
            decoration: InputDecoration(
              labelText: S.t('zakat_karat'),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              isDense: true,
            ),
            items: [
              for (final k in goldKarats)
                if (!others.contains(k)) DropdownMenuItem(value: k, child: Text('$k')),
            ],
            onChanged: (k) => setState(() => row.karat = k ?? row.karat),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _AmountField(
            controller: row.grams,
            label: S.t('zakat_grams'),
            fieldKey: 'zakat_gold_$i',
            bottom: 0,
          ),
        ),
        if (_rows.length > 1)
          IconButton(
            key: ValueKey('gold_remove_$i'),
            tooltip: S.t('zakat_remove_karat'),
            onPressed: () => _removeRow(i),
            icon: const Icon(Icons.remove_circle_outline_rounded, color: AppColors.textMuted),
          ),
      ]),
    );
  }

  Widget _priceStatus() {
    final (IconData icon, String text) = switch (_priceState) {
      _PriceState.loading => (Icons.sync_rounded, S.t('zakat_prices_loading')),
      _PriceState.auto => (
          Icons.check_circle_outline_rounded,
          _priceDate.isEmpty ? S.t('zakat_prices_auto') : '${S.t('zakat_prices_auto')} ($_priceDate)'
        ),
      _PriceState.manual => (Icons.edit_outlined, S.t('zakat_prices_manual')),
      _PriceState.failed => (Icons.wifi_off_rounded, S.t('zakat_prices_failed')),
      _PriceState.idle => (Icons.sync_rounded, S.t('zakat_prices_loading')),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Icon(icon, size: 18, color: AppColors.gold),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              key: const ValueKey('prices_status'), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ),
        TextButton.icon(
          key: const ValueKey('prices_refresh'),
          onPressed: _priceState == _PriceState.loading ? null : _fetchPrices,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(S.t('zakat_prices_refresh')),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price24 = parseAmount(_goldPrice.text);
    final otherKarats = [
      for (final k in goldKarats)
        if (k != 24 && _usedKarats.contains(k)) k
    ];
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_calculator'))),
      body: ListView(
        key: const ValueKey('calc_list'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _Section(title: S.t('zakat_title'), subtitle: S.t('zakat_intro'), children: [
            _AmountField(controller: _cash, label: S.t('zakat_cash'), fieldKey: 'zakat_cash'),
            _AmountField(controller: _trade, label: S.t('zakat_trade'), fieldKey: 'zakat_trade'),
            _AmountField(controller: _silver, label: S.t('zakat_silver_grams'), fieldKey: 'zakat_silver'),
          ]),
          const SizedBox(height: 12),
          _Section(title: S.t('zakat_gold_title'), subtitle: S.t('zakat_gold_intro'), children: [
            for (var i = 0; i < _rows.length; i++) _goldRow(i),
            if (_rows.length < goldKarats.length)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('gold_add'),
                  onPressed: _addRow,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: Text(S.t('zakat_add_karat')),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          _Section(title: S.t('zakat_prices'), subtitle: S.t('zakat_prices_hint'), children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                key: const ValueKey('zakat_currency'),
                initialValue: _currency,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: S.t('zakat_currency'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  isDense: true,
                ),
                items: [
                  for (final c in zakatCurrencies.keys)
                    DropdownMenuItem(value: c, child: Text(_currencyName(c), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (c) => _setCurrency(c ?? _currency),
              ),
            ),
            _priceStatus(),
            _AmountField(
              controller: _goldPrice,
              label: S.t('zakat_gold_price'),
              fieldKey: 'zakat_gold_price',
              onChanged: _priceEdited,
              helper: _suggestedGold > 0 && _priceState != _PriceState.auto
                  ? '${S.t('zakat_suggested')} ${formatMoney(_suggestedGold)}'
                  : null,
            ),
            for (final k in otherKarats)
              _AmountField(
                controller: _priceCtl(k),
                label: '${S.t('zakat_karat_price')} $k',
                fieldKey: 'zakat_price_$k',
                onChanged: (_) => setState(() {}),
                hint: price24 > 0 && price24.isFinite ? formatMoney(derivedKaratPrice(price24, k)) : null,
                helper: S.t('zakat_karat_derived'),
              ),
            _AmountField(
              controller: _silverPrice,
              label: S.t('zakat_silver_price'),
              fieldKey: 'zakat_silver_price',
              onChanged: _priceEdited,
              helper: _suggestedSilver > 0 && _priceState != _PriceState.auto
                  ? '${S.t('zakat_suggested')} ${formatMoney(_suggestedSilver)}'
                  : null,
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
  final String? hint;
  final ValueChanged<String>? onChanged;
  final double bottom;
  const _AmountField({
    required this.controller,
    required this.label,
    required this.fieldKey,
    this.helper,
    this.hint,
    this.onChanged,
    this.bottom = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: TextField(
        key: ValueKey(fieldKey),
        controller: controller,
        onChanged: onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          helperMaxLines: 2,
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.textMuted),
          // السعر المحسوب يبان جوه الخانة الفاضية، مش بعد ما تدوس عليها
          floatingLabelBehavior: hint == null ? null : FloatingLabelBehavior.always,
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
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700)),
        if (due) ...[
          const SizedBox(height: 6),
          FittedBox(
            child: Text(formatMoney(r.zakat),
                key: const ValueKey('zakat_amount'),
                style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
          ),
        ],
        const SizedBox(height: 10),
        if (r.goldValue > 0)
          _line('${S.t('zakat_gold_value')} (${formatMoney(r.pureGoldGrams)} ${S.t('zakat_pure_grams')})',
              formatMoney(r.goldValue)),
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
