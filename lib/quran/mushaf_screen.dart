import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'mushaf.dart';
import 'quran_audio_screen.dart' show NowPlayingBar;
import 'recitation.dart';
import 'reciters.dart';
import 'surahs.dart';

/// المصحف للقراءة: فهرس السور، والسورة بخط المصحف، وبيفتكر وقفت فين
class MushafScreen extends StatefulWidget {
  /// true لما الشاشة تبقى تبويب «المصحف» جوه QuranScreen
  final bool embedded;
  const MushafScreen({super.key, this.embedded = false});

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
    final body = FutureBuilder<Mushaf>(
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
                child: Text('${s.number}',
                    style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700)),
              ),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${S.t(s.meccan ? 'quran_meccan' : 'quran_medinan')} • ${S.t('mushaf_ayahs')} ${s.ayahs}'),
              onTap: () => _open(context, s),
            );
          },
        );
      },
    );
    if (widget.embedded) return body;
    return Scaffold(appBar: AppBar(title: Text(S.t('quran_tab_read'))), body: body);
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
  final rec = Recitation.instance;
  late int _n = widget.number;
  MushafPrefs? _prefs;
  double _font = 26;

  /// علامة صغيرة في أول كل آية، عشان الشاشة تنزل للآية اللي بتتقري
  List<GlobalKey> _anchors = const [];
  final _bismillahKey = GlobalKey();
  List<TapGestureRecognizer> _taps = const [];

  /// المستخدم شغّل التلاوة من هنا: الشاشة تمشي مع القارئ، ولو السورة خلصت تنقل للي بعدها
  bool _follow = false;
  AyahRef? _shown;

  @override
  void initState() {
    super.initState();
    rec.addListener(_onRecitation);
    // لو التلاوة شغالة أصلًا في السورة دي، الشاشة تمشي معاها
    _follow = rec.active && rec.surah?.number == _n;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefs == null) {
      final prefs = AppScope.of(context).prefs;
      rec.attach(prefs);
      _prefs = MushafPrefs(prefs);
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
      if (_follow && _scrollToCurrent(animate: false)) return;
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

  /// الآية اللي بتتقري دلوقتي في السورة المفتوحة (null لو مفيش)
  AyahRef? get _current => rec.active && rec.surah?.number == _n ? rec.current : null;

  void _onRecitation() {
    if (!mounted) return;
    final s = rec.surah;
    // التلاوة شغالة في السورة المفتوحة: الشاشة تمشي معاها
    if (rec.active && s?.number == _n) _follow = true;
    // السورة خلصت والقارئ كمّل في اللي بعدها: المصحف يقلب معاه
    if (_follow && rec.active && s != null && s.number != _n) {
      _go(s.number);
      _shown = null;
    }
    if (!rec.active) _follow = false;
    final cur = _current;
    if (cur != _shown) {
      _shown = cur;
      if (_follow && cur != null) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
    }
    setState(() {});
  }

  bool _scrollToCurrent({bool animate = true}) {
    final cur = _current;
    if (cur == null) return false;
    final key = cur.bismillah ? _bismillahKey : (cur.ayah - 1 < _anchors.length ? _anchors[cur.ayah - 1] : null);
    final ctx = key?.currentContext;
    if (ctx == null) return false;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.3,
      duration: animate ? const Duration(milliseconds: 350) : Duration.zero,
      curve: Curves.easeOut,
    );
    return true;
  }

  /// يشغّل السورة المفتوحة من الآية دي (رقم الآية من 1، و0 = من الأول)
  void _playFrom(Surah surah, int ayah) {
    HapticFeedback.selectionClick();
    final index = ayah <= 0 ? 0 : ayah - 1 + (surah.bismillahBefore ? 1 : 0);
    _follow = true;
    Analytics.action('mushaf', 'play');
    rec.playSurah(surah, index: index);
  }

  void _togglePlay(Surah surah) {
    if (rec.active && rec.surah?.number == _n) {
      _follow = true;
      rec.togglePause();
    } else {
      _playFrom(surah, 0);
    }
  }

  void _prepare(Surah surah, int count) {
    if (_anchors.length == count && _taps.length == count) return;
    for (final t in _taps) {
      t.dispose();
    }
    _anchors = List.generate(count, (_) => GlobalKey());
    _taps = List.generate(count, (i) => TapGestureRecognizer()..onTap = () => _playFrom(surah, i + 1));
  }

  @override
  void dispose() {
    rec.removeListener(_onRecitation);
    _prefs?.save(_n, _fraction);
    for (final t in _taps) {
      t.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mushaf = Mushaf.load();
    final surah = SurahIndex.byNumber(_n);
    final text = Theme.of(context).colorScheme.onSurface;
    final here = rec.active && rec.surah?.number == _n;
    final playing = here && rec.isPlaying;
    return Scaffold(
      appBar: AppBar(
        title: Text(surah?.name ?? ''),
        actions: [
          IconButton(
            key: const ValueKey('mushaf_play'),
            tooltip: S.t(playing ? 'quran_pause' : 'mushaf_play'),
            icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                color: AppColors.gold),
            onPressed: surah == null ? null : () => _togglePlay(surah),
          ),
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
      bottomNavigationBar: here ? const NowPlayingBar() : null,
      body: FutureBuilder<Mushaf>(
        future: mushaf,
        builder: (context, snap) {
          final m = snap.data;
          if (m == null || surah == null) return const Center(child: CircularProgressIndicator());
          final ayat = m.ayat(_n);
          _prepare(surah, ayat.length);
          final cur = _current;
          final quran = TextStyle(fontFamily: quranFont, fontSize: _font, height: 2.0, color: text);
          final mark = quran.copyWith(color: AppColors.gold);
          final lit = AppColors.gold.withValues(alpha: 0.28);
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
                    key: _bismillahKey,
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(m.bismillah,
                        key: const ValueKey('mushaf_bismillah'),
                        textAlign: TextAlign.center,
                        style: cur?.bismillah == true ? quran.copyWith(backgroundColor: lit) : quran),
                  ),
                if (!here)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(S.t('mushaf_tap_hint'),
                        key: const ValueKey('mushaf_tap_hint'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(children: [
                    for (var i = 0; i < ayat.length; i++) ...[
                      WidgetSpan(child: SizedBox(key: _anchors[i], width: 0, height: _font)),
                      TextSpan(
                        text: ayat[i],
                        style: cur != null && !cur.bismillah && cur.ayah == i + 1
                            ? quran.copyWith(backgroundColor: lit)
                            : quran,
                        recognizer: _taps[i],
                      ),
                      TextSpan(text: ' ۝${arabicDigits(i + 1)} ', style: mark, recognizer: _taps[i]),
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
