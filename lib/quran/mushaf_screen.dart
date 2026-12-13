import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'mushaf.dart';
import 'surahs.dart';

/// المصحف للقراءة: فهرس السور، وصفحات مصحف المدينة (604 صفحة) بخط المصحف، وبيفتكر وقفت فين
class MushafScreen extends StatefulWidget {
  /// true لما الشاشة تبقى تبويب «المصحف» جوه QuranScreen
  final bool embedded;
  const MushafScreen({super.key, this.embedded = false});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

/// طريقة التقليب: صفحة صفحة للجنب زي المصحف المطبوع، أو الصفحات ورا بعض لتحت
enum MushafMode { pages, scroll }

class MushafPrefs {
  final SharedPreferences prefs;
  const MushafPrefs(this.prefs);

  /// آخر صفحة. النسخة اللي قبل كده كانت بتحفظ آخر سورة بس (mushaf_last)، فبنكمّل من أول صفحتها
  int? lastPage(Mushaf m) {
    final p = prefs.getInt('mushaf_page');
    if (p != null) return p.clamp(1, Mushaf.pageCount);
    final s = prefs.getInt('mushaf_last');
    if (s == null || s < 1 || s > SurahIndex.count) return null;
    return m.pageOf(s, 1);
  }

  Future<void> savePage(int p) => prefs.setInt('mushaf_page', p);

  double get fontSize => prefs.getDouble('mushaf_font') ?? 26;
  Future<void> setFontSize(double v) => prefs.setDouble('mushaf_font', v);

  MushafMode get mode => prefs.getString('mushaf_mode') == 'scroll' ? MushafMode.scroll : MushafMode.pages;
  Future<void> setMode(MushafMode m) => prefs.setString('mushaf_mode', m.name);
}

class _MushafScreenState extends State<MushafScreen> {
  late final Future<Mushaf> _future = Mushaf.load();

  void _open(BuildContext context, int page) {
    Analytics.action('mushaf', 'open');
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => MushafReaderScreen(page: page)))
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
        final m = snap.data;
        final surahs = SurahIndex.cached;
        if (m == null || surahs == null) return const Center(child: CircularProgressIndicator());
        final last = prefs.lastPage(m);
        return ListView.builder(
          key: const ValueKey('mushaf_list'),
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
          itemCount: surahs.length + 2,
          itemBuilder: (context, i) {
            if (i == 0) {
              if (last == null) return const SizedBox.shrink();
              final at = SurahIndex.byNumber(m.page(last).first.surah);
              return Card(
                key: const ValueKey('mushaf_continue'),
                color: AppColors.gold.withValues(alpha: 0.15),
                child: ListTile(
                  leading: const Icon(Icons.bookmark_rounded, color: AppColors.gold),
                  title: Text(S.t('mushaf_continue')),
                  subtitle: Text('${at?.name ?? ''} • ${S.t('mushaf_page')} $last'),
                  onTap: () => _open(context, last),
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
            final page = m.pageOf(s.number, 1);
            return ListTile(
              key: ValueKey('mushaf_surah_${s.number}'),
              leading: CircleAvatar(
                backgroundColor: AppColors.green,
                child: Text('${s.number}',
                    style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700)),
              ),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${S.t(s.meccan ? 'quran_meccan' : 'quran_medinan')} • ${S.t('mushaf_ayahs')} ${s.ayahs}'
                  ' • ${S.t('mushaf_page')} $page'),
              onTap: () => _open(context, page),
            );
          },
        );
      },
    );
    if (widget.embedded) return body;
    return Scaffold(appBar: AppBar(title: Text(S.t('quran_tab_read'))), body: body);
  }
}

/// صفحات المصحف. التلاوة بتشتغل من هنا، والآية اللي بتتقري بتتلوّن والصفحة بتقلب معاها.
class MushafReaderScreen extends StatefulWidget {
  final int page;
  const MushafReaderScreen({super.key, required this.page});

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  late int _page = widget.page.clamp(1, Mushaf.pageCount);
  MushafPrefs? _prefs;
  double _font = 26;
  MushafMode _mode = MushafMode.pages;
  Mushaf? _m;

  late PageController _pager = PageController(initialPage: _page - 1);

  /// في وضع «لتحت» القائمة بتتبني حوالين صفحة البداية، عشان الفتح على أي صفحة يبقى على طول
  late int _center = _page;
  final _centerKey = UniqueKey();
  final _scroll = ScrollController();
  final _pageKeys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    Mushaf.load().then((m) {
      if (mounted) setState(() => _m = m);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefs == null) {
      final prefs = AppScope.of(context).prefs;
      _prefs = MushafPrefs(prefs);
      _font = _prefs!.fontSize;
      _mode = _prefs!.mode;
      _prefs!.savePage(_page);
    }
  }

  @override
  void dispose() {
    _pager.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _setPage(int p) {
    if (p == _page) return;
    setState(() => _page = p);
    _prefs?.savePage(p);
  }

  void _setFont(double v) {
    setState(() => _font = v.clamp(18, 44));
    _prefs!.setFontSize(_font);
  }

  void _toggleMode() {
    HapticFeedback.selectionClick();
    final next = _mode == MushafMode.pages ? MushafMode.scroll : MushafMode.pages;
    _prefs!.setMode(next);
    Analytics.action('mushaf', 'mode_${next.name}');
    final old = _pager;
    setState(() {
      _mode = next;
      _center = _page;
      _pager = PageController(initialPage: _page - 1);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// في وضع «لتحت»: بعد ما التمرير يقف بنسجّل الصفحة اللي فوق في الشاشة
  bool _onScrollEnd(ScrollEndNotification n) {
    final viewport = n.context?.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.attached) return false;
    final top = viewport.localToGlobal(Offset.zero).dy + 80;
    int? best;
    var bestY = double.negativeInfinity;
    _pageKeys.forEach((p, k) {
      final r = k.currentContext?.findRenderObject() as RenderBox?;
      if (r == null || !r.attached) return;
      final y = r.localToGlobal(Offset.zero).dy;
      if (y <= top && y > bestY) {
        bestY = y;
        best = p;
      }
    });
    if (best != null) _setPage(best!);
    return false;
  }

  bool get _dark => Theme.of(context).brightness == Brightness.dark;

  @override
  Widget build(BuildContext context) {
    final m = _m;
    final first = m == null ? null : SurahIndex.byNumber(m.page(_page).first.surah);
    return Scaffold(
      appBar: AppBar(
        title: Text(first?.name ?? '', key: const ValueKey('mushaf_title')),
        actions: [
          IconButton(
            key: const ValueKey('mushaf_mode'),
            tooltip: S.t(_mode == MushafMode.pages ? 'mushaf_mode_scroll' : 'mushaf_mode_pages'),
            icon: Icon(_mode == MushafMode.pages ? Icons.swap_vert_rounded : Icons.swap_horiz_rounded),
            onPressed: _prefs == null ? null : _toggleMode,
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
      // خلفية صافية من غير زخرفة التطبيق، عشان الصفحة تبان زي ورق المصحف
      backgroundColor: _dark ? AppColors.paperBackdropDark : AppColors.paperBackdrop,
      body: m == null
          ? const Center(child: CircularProgressIndicator())
          : _mode == MushafMode.pages
              ? _pagesView(m)
              : _scrollView(m),
    );
  }

  Widget _pagesView(Mushaf m) => PageView.builder(
        key: const ValueKey('mushaf_pager'),
        controller: _pager,
        itemCount: Mushaf.pageCount,
        onPageChanged: (i) => _setPage(i + 1),
        itemBuilder: (context, i) => SingleChildScrollView(
          key: PageStorageKey('mushaf_page_scroll_${i + 1}'),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          child: _buildPage(m, i + 1),
        ),
      );

  Widget _scrollView(Mushaf m) => NotificationListener<ScrollEndNotification>(
        onNotification: _onScrollEnd,
        child: Scrollbar(
          controller: _scroll,
          child: CustomScrollView(
            key: const ValueKey('mushaf_scroll'),
            controller: _scroll,
            center: _centerKey,
            slivers: [
              // الصفحات اللي قبل صفحة البداية بتتبني لفوق
              SliverList.builder(
                itemCount: _center - 1,
                itemBuilder: (context, i) => _scrollPage(m, _center - 1 - i),
              ),
              SliverList.builder(
                key: _centerKey,
                itemCount: Mushaf.pageCount - _center + 1,
                itemBuilder: (context, i) => _scrollPage(m, _center + i),
              ),
            ],
          ),
        ),
      );

  Widget _scrollPage(Mushaf m, int p) => Padding(
        key: _pageKeys.putIfAbsent(p, GlobalKey.new),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: _buildPage(m, p),
      );

  /// صفحة واحدة: فوق اسم السورة والجزء، وبعدين الآيات، وتحت رقم الصفحة.
  /// لو سورة بتبدأ في الصفحة بيظهر اسمها في إطار والبسملة (ماعدا الفاتحة والتوبة).
  Widget _buildPage(Mushaf m, int p) {
    final dark = _dark;
    final ink = dark ? AppColors.paperInkDark : AppColors.paperInk;
    final quran = TextStyle(fontFamily: quranFont, fontSize: _font, height: 2.1, color: ink);
    final mark = quran.copyWith(color: AppColors.gold);
    const meta = TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700);
    final ayat = m.page(p);

    // آيات الصفحة متقسّمة على السور اللي فيها
    final parts = <List<PageAyah>>[];
    for (final a in ayat) {
      if (parts.isEmpty || parts.last.first.surah != a.surah) parts.add([]);
      parts.last.add(a);
    }

    final children = <Widget>[
      Row(children: [
        Expanded(child: Text(SurahIndex.byNumber(ayat.first.surah)?.name ?? '', style: meta)),
        Text('${S.t('mushaf_juz')} ${arabicDigits(m.juzOfPage(p))}', style: meta),
      ]),
    ];
    for (final part in parts) {
      final surah = SurahIndex.byNumber(part.first.surah)!;
      if (part.first.ayah == 1) {
        children.add(_SurahBanner(
          key: ValueKey('mushaf_header_${surah.number}'),
          surah: surah,
          fontSize: _font,
        ));
        if (surah.bismillahBefore) {
          children.add(Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(m.bismillah,
                key: ValueKey('mushaf_bismillah_${surah.number}'),
                textAlign: TextAlign.center,
                style: quran),
          ));
        }
      }
      children.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text.rich(
          TextSpan(children: [
            for (final a in part) ...[
              TextSpan(text: a.text, style: quran),
              TextSpan(text: ' ۝${arabicDigits(a.ayah)} ', style: mark),
            ],
          ]),
          key: ValueKey('mushaf_text_${p}_${surah.number}'),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      ));
    }
    children.add(Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(arabicDigits(p),
          key: ValueKey('mushaf_page_no_$p'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800)),
    ));
    // إطار دهبي مزدوج حوالين ورقة صافية
    return Container(
      key: ValueKey('mushaf_page_$p'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? AppColors.paperDark : AppColors.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.85), width: 1.6),
        boxShadow: dark ? null : [BoxShadow(color: AppColors.gold.withValues(alpha: 0.12), blurRadius: 12)],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.45), width: 0.8),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
}

/// اسم السورة أول ما تبدأ: شريط كحلي بإطار دهبي، وعلى جنب مكية أو مدنية وعدد آياتها
class _SurahBanner extends StatelessWidget {
  final Surah surah;
  final double fontSize;
  const _SurahBanner({super.key, required this.surah, required this.fontSize});

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: const TextStyle(color: AppColors.goldLight, fontSize: 12, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final count = arabicDigits(surah.ayahs);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold, width: 1.4),
      ),
      child: Row(children: [
        _chip(S.t(surah.meccan ? 'quran_meccan' : 'quran_medinan')),
        Expanded(
          child: Text(S.t('mushaf_surah_title').replaceAll('{name}', surah.nameAr),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontFamily: quranFont, fontSize: fontSize * 0.85, height: 1.8, color: Colors.white)),
        ),
        _chip('$count ${S.t(surah.ayahs <= 10 ? 'quran_ayah_few' : 'quran_ayah_one')}'),
      ]),
    );
  }
}
