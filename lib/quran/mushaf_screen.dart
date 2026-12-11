import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'mushaf.dart';
import 'surahs.dart';

/// المصحف للقراءة: فهرس السور، والسورة بخط المصحف، وبيفتكر وقفت فين
class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class MushafPrefs {
  final SharedPreferences prefs;
  const MushafPrefs(this.prefs);

  int? get lastSurah => prefs.getInt('mushaf_last');
  double position(int n) => prefs.getDouble('mushaf_pos_$n') ?? 0;
  double get fontSize => prefs.getDouble('mushaf_font') ?? 26;

  Future<void> save(int n, double pos) async {
    await prefs.setInt('mushaf_last', n);
    await prefs.setDouble('mushaf_pos_$n', pos.clamp(0.0, 1.0));
  }

  Future<void> setFontSize(double v) => prefs.setDouble('mushaf_font', v);
}

class _MushafScreenState extends State<MushafScreen> {
  late final Future<Mushaf> _future = Mushaf.load();

  void _open(BuildContext context, Surah s) {
    Analytics.action('mushaf', 'open');
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => SurahReaderScreen(number: s.number)))
        .then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = MushafPrefs(AppScope.of(context).prefs);
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_mushaf'))),
      body: FutureBuilder<Mushaf>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(S.t('mushaf_error'))));
          }
          final surahs = SurahIndex.cached;
          if (!snap.hasData || surahs == null) return const Center(child: CircularProgressIndicator());
          final last = prefs.lastSurah;
          final lastSurah = last == null ? null : SurahIndex.byNumber(last);
          return ListView.builder(
            key: const ValueKey('mushaf_list'),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            itemCount: surahs.length + 2,
            itemBuilder: (context, i) {
              if (i == 0) {
                if (lastSurah == null) return const SizedBox.shrink();
                return Card(
                  key: const ValueKey('mushaf_continue'),
                  color: AppColors.gold.withValues(alpha: 0.15),
                  child: ListTile(
                    leading: const Icon(Icons.bookmark_rounded, color: AppColors.gold),
                    title: Text(S.t('mushaf_continue')),
                    subtitle: Text(lastSurah.name),
                    onTap: () => _open(context, lastSurah),
                  ),
                );
              }
              if (i == surahs.length + 1) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(S.t('mushaf_source'),
                      textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                );
              }
              final s = surahs[i - 1];
              return ListTile(
                key: ValueKey('mushaf_surah_${s.number}'),
                leading: CircleAvatar(
                  backgroundColor: AppColors.green,
                  child: Text('${s.number}', style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700)),
                ),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${S.t(s.meccan ? 'quran_meccan' : 'quran_medinan')} • ${S.t('mushaf_ayahs')} ${s.ayahs}'),
                onTap: () => _open(context, s),
              );
            },
          );
        },
      ),
    );
  }
}

class SurahReaderScreen extends StatefulWidget {
  final int number;
  const SurahReaderScreen({super.key, required this.number});

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final _scroll = ScrollController();
  late int _n = widget.number;
  MushafPrefs? _prefs;
  double _font = 26;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefs == null) {
      _prefs = MushafPrefs(AppScope.of(context).prefs);
      _font = _prefs!.fontSize;
      _restore();
    }
  }

  void _restore() {
    final pos = _prefs!.position(_n);
    // آخر سورة بتتسجّل أول ما تتفتح، عشان «كمّل» يظهر على طول لما ترجع للفهرس
    _prefs!.save(_n, pos);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      _scroll.jumpTo((pos * max).clamp(0.0, max));
    });
  }

  double get _fraction {
    if (!_scroll.hasClients) return 0;
    final max = _scroll.position.maxScrollExtent;
    return max <= 0 ? 0 : _scroll.offset / max;
  }

  void _go(int n) {
    _prefs!.save(_n, _fraction);
    setState(() => _n = n);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _prefs!.save(n, 0);
  }

  void _setFont(double v) {
    setState(() => _font = v.clamp(18, 44));
    _prefs!.setFontSize(_font);
  }

  @override
  void dispose() {
    _prefs?.save(_n, _fraction);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mushaf = Mushaf.load();
    final surah = SurahIndex.byNumber(_n);
    final text = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      appBar: AppBar(
        title: Text(surah?.name ?? ''),
        actions: [
          IconButton(
            key: const ValueKey('mushaf_smaller'),
            tooltip: S.t('mushaf_smaller'),
            icon: const Icon(Icons.text_decrease_rounded),
            onPressed: () => _setFont(_font - 2),
          ),
          IconButton(
            key: const ValueKey('mushaf_bigger'),
            tooltip: S.t('mushaf_bigger'),
            icon: const Icon(Icons.text_increase_rounded),
            onPressed: () => _setFont(_font + 2),
          ),
        ],
      ),
      body: FutureBuilder<Mushaf>(
        future: mushaf,
        builder: (context, snap) {
          final m = snap.data;
          if (m == null || surah == null) return const Center(child: CircularProgressIndicator());
          final ayat = m.ayat(_n);
          final quran = TextStyle(fontFamily: quranFont, fontSize: _font, height: 2.0, color: text);
          final mark = quran.copyWith(color: AppColors.gold);
          return Scrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              key: const ValueKey('mushaf_scroll'),
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.gold, width: 1.2),
                    color: AppColors.green.withValues(alpha: 0.08),
                  ),
                  child: Text(S.t('mushaf_surah_title').replaceAll('{name}', surah.nameAr),
                      key: const ValueKey('mushaf_header'),
                      textAlign: TextAlign.center,
                      style: quran.copyWith(fontSize: _font * 0.9)),
                ),
                if (surah.bismillahBefore)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(m.bismillah,
                        key: const ValueKey('mushaf_bismillah'), textAlign: TextAlign.center, style: quran),
                  ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(children: [
                    for (var i = 0; i < ayat.length; i++) ...[
                      TextSpan(text: ayat[i], style: quran),
                      TextSpan(text: ' ۝${arabicDigits(i + 1)} ', style: mark),
                    ],
                  ]),
                  key: const ValueKey('mushaf_text'),
                  textAlign: TextAlign.justify,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 20),
                Row(children: [
                  if (_n > 1)
                    TextButton.icon(
                      key: const ValueKey('mushaf_prev'),
                      onPressed: () => _go(_n - 1),
                      icon: const Icon(Icons.chevron_right_rounded),
                      label: Text(SurahIndex.byNumber(_n - 1)!.name),
                    ),
                  const Spacer(),
                  if (_n < SurahIndex.count)
                    TextButton.icon(
                      key: const ValueKey('mushaf_next'),
                      onPressed: () => _go(_n + 1),
                      icon: const Icon(Icons.chevron_left_rounded),
                      label: Text(SurahIndex.byNumber(_n + 1)!.name),
                    ),
                ]),
              ]),
            ),
          );
        },
      ),
    );
  }
}
