import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../theme.dart';
import 'content.dart';
import 'content_store.dart';
import 'content_widgets.dart';

/// أذكار الصباح أو المساء: ذكر واحد في الصفحة بخط كبير، تدوس على الذكر أو العدّاد الكبير فينقص،
/// ولما يخلص ينقلك للي بعده. التقدّم بيتحفظ لليوم ده (ContentStore) وبيتصفّر تاني يوم.
class AdhkarScreen extends StatelessWidget {
  /// morning أو evening
  final String kind;
  const AdhkarScreen({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    return ContentLoader(
      bookId: kind,
      builder: (context, book) => AdhkarReader(kind: kind, book: book),
      wrap: (child) => Scaffold(appBar: AppBar(title: Text(S.t('f_$kind'))), body: child),
    );
  }
}

class AdhkarReader extends StatefulWidget {
  /// رقم الكتاب: morning أو evening أو hisn. التقدّم والمفضّلة بيتحفظوا تحته.
  final String kind;
  final ContentBook book;

  /// باب واحد من كتاب (زي باب من حصن المسلم): بنقرا عناصره بس بدل الكتاب كله
  final ContentSection? section;
  const AdhkarReader({super.key, required this.kind, required this.book, this.section});

  /// تذكير الصباح والمساء بس، أبواب حصن المسلم مالهاش وقت ثابت
  bool get hasReminder => kind == 'morning' || kind == 'evening';
  String get title => section?.title ?? S.t('f_$kind');

  @override
  State<AdhkarReader> createState() => _AdhkarReaderState();
}

class _AdhkarReaderState extends State<AdhkarReader> {
  late final List<ContentItem> _items = (widget.section?.items ?? widget.book.allItems).toList();
  late ContentStore _store;
  PageController? _pager;
  int _page = 0;
  bool _sheetShown = false;

  int _done(ContentItem i) => _store.done(widget.kind, i.id);
  bool _finished(ContentItem i) => _done(i) >= i.count;
  int get _finishedCount => _items.where(_finished).length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = AppScope.of(context).content;
    if (_pager == null) {
      // نفتح على أول ذكر لسه ماخلصش النهارده
      final first = _items.indexWhere((i) => !_finished(i));
      _page = first < 0 ? 0 : first;
      _pager = PageController(initialPage: _page);
    }
  }

  @override
  void dispose() {
    _pager?.dispose();
    super.dispose();
  }

  void _goTo(int i) {
    final pager = _pager;
    if (i < 0 || i >= _items.length || pager == null || !pager.hasClients) return;
    pager.animateToPage(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  /// أول ذكر لسه ماخلصش بعد الحالي (ولو مفيش بعده، نلفّ من الأول)
  int _nextOpen(int i) {
    for (var k = 1; k <= _items.length; k++) {
      final j = (i + k) % _items.length;
      if (!_finished(_items[j])) return j;
    }
    return i;
  }

  Future<void> _tap(int i) async {
    final item = _items[i];
    if (_finished(item)) {
      if (_finishedCount == _items.length) {
        if (_items.length > 1) _allDone();
      } else {
        _goTo(_nextOpen(i));
      }
      return;
    }
    final finished = await _store.tap(widget.kind, item.id, item.count);
    if (!finished) {
      HapticFeedback.selectionClick();
      return;
    }
    // اهتزاز حقيقي عند إكمال الذكر (HapticFeedback بيبقى مقفول في موبايلات كتير)
    KashefNative.vibrate(150);
    // باب فيه دعاء واحد: الكارت بيبهت وخلاص، من غير شاشة «خلصت» على كل دعاء
    if (_items.length == 1) return;
    if (_finishedCount == _items.length) {
      Analytics.action(widget.kind, 'complete');
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) _allDone();
      return;
    }
    await Future.delayed(const Duration(milliseconds: 380));
    if (mounted && _page == i) _goTo(_nextOpen(i));
  }

  Future<void> _restart() async {
    if (widget.section == null) {
      await _store.resetToday(widget.kind);
    } else {
      // نصفّر الباب ده بس، مش حصن المسلم كله
      await _store.resetItems(widget.kind, _items.map((i) => i.id));
    }
    _sheetShown = false;
    _goTo(0);
  }

  Future<void> _allDone() async {
    if (_sheetShown) return;
    _sheetShown = true;
    final again = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold.withValues(alpha: 0.15)),
              child: const Icon(Icons.check_rounded, color: AppColors.gold, size: 44),
            ),
            const SizedBox(height: 14),
            Text(S.t('adhkar_accept'),
                key: const ValueKey('adhkar_done_sheet'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: dhikrFont, fontSize: 28, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${S.t('adhkar_completed')} ${widget.title}',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('adhkar_again'),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(S.t('adhkar_again')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('adhkar_close'),
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(S.t('adhkar_close')),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
    if (!mounted) return;
    if (again == true) {
      await _restart();
    } else if (again == false) {
      Navigator.of(context).maybePop();
    } else {
      _sheetShown = false;
    }
  }

  Future<void> _toggleAlert() async {
    final prayer = AppScope.of(context).prayer;
    final on = prayer.adhkarAlert(widget.kind);
    await prayer.setAdhkarAlert(widget.kind, !on);
    if (!on) Analytics.action(widget.kind, 'reminder_on');
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(on
              ? S.t('adhkar_remind_off')
              : '${S.t('adhkar_remind_on')}: ${S.t('adhkar_remind_${widget.kind}_sub')}')));
  }

  @override
  Widget build(BuildContext context) {
    final prayer = AppScope.of(context).prayer;
    return ListenableBuilder(
      listenable: Listenable.merge([_store, prayer]),
      builder: (context, _) {
        final total = _items.length;
        final page = _page.clamp(0, total - 1);
        final item = _items[page];
        final alertOn = widget.hasReminder && prayer.adhkarAlert(widget.kind);
        return Scaffold(
          appBar: AppBar(
            // اسم الباب طويل غالبًا، فبيظهر كامل تحت، وفوق اسم الكتاب
            title: Text(S.t('f_${widget.kind}')),
            actions: [
              IconButton(
                key: const ValueKey('adhkar_font_smaller'),
                tooltip: S.t('adhkar_font_smaller'),
                icon: const Icon(Icons.text_decrease_rounded),
                onPressed:
                    _store.fontSize <= ContentStore.minFont ? null : () => _store.setFontSize(_store.fontSize - 2),
              ),
              IconButton(
                key: const ValueKey('adhkar_font_larger'),
                tooltip: S.t('adhkar_font_larger'),
                icon: const Icon(Icons.text_increase_rounded),
                onPressed:
                    _store.fontSize >= ContentStore.maxFont ? null : () => _store.setFontSize(_store.fontSize + 2),
              ),
              PopupMenuButton<String>(
                key: const ValueKey('adhkar_menu'),
                onSelected: (v) {
                  if (v == 'restart') _restart();
                  if (v == 'tashkeel') _store.setHideTashkeel(!_store.hideTashkeel);
                  if (v == 'alert') _toggleAlert();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    key: const ValueKey('adhkar_reset'),
                    value: 'restart',
                    child: Row(children: [
                      const Icon(Icons.restart_alt_rounded),
                      const SizedBox(width: 12),
                      Text(S.t('content_reset')),
                    ]),
                  ),
                  CheckedPopupMenuItem(
                    key: const ValueKey('adhkar_tashkeel'),
                    value: 'tashkeel',
                    checked: _store.hideTashkeel,
                    child: Text(S.t('adhkar_hide_tashkeel')),
                  ),
                  if (widget.hasReminder)
                    CheckedPopupMenuItem(
                      key: const ValueKey('adhkar_alert'),
                      value: 'alert',
                      checked: alertOn,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(S.t('adhkar_remind')),
                            Text(S.t('adhkar_remind_${widget.kind}_sub'),
                                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                          ]),
                    ),
                ],
              ),
            ],
          ),
          body: Column(children: [
            if (widget.section != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
                child: Text(widget.section!.title,
                    key: const ValueKey('adhkar_section_title'),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: dhikrFont, fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.gold)),
              ),
            _ProgressHeader(page: page, total: total, done: _finishedCount),
            Expanded(
              child: PageView.builder(
                key: const ValueKey('adhkar_pager'),
                controller: _pager,
                itemCount: total,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (context, i) => _DhikrPage(
                  kind: widget.kind,
                  item: _items[i],
                  done: _done(_items[i]),
                  store: _store,
                  onTap: () => _tap(i),
                ),
              ),
            ),
            _BottomControls(
              done: _done(item),
              count: item.count,
              canPrev: page > 0,
              canNext: page < total - 1,
              onPrev: () => _goTo(page - 1),
              onNext: () => _goTo(page + 1),
              onCount: () => _tap(page),
            ),
          ]),
        );
      },
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  final int page;
  final int total;
  final int done;
  const _ProgressHeader({required this.page, required this.total, required this.done});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);
    final all = done == total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
      child: Row(children: [
        Text('${page + 1} ${S.t('adhkar_of')} $total',
            key: const ValueKey('adhkar_position'),
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: muted)),
        const SizedBox(width: 12),
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: total == 0 ? 0 : done / total),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              key: const ValueKey('adhkar_progress'),
              value: v,
              minHeight: 7,
              borderRadius: BorderRadius.circular(8),
              color: AppColors.gold,
              backgroundColor: AppColors.gold.withValues(alpha: 0.15),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(all ? '✓' : '${S.t('adhkar_finished')} $done',
            key: const ValueKey('adhkar_count'),
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: all ? AppColors.gold : muted)),
      ]),
    );
  }
}

/// صفحة ذكر واحد: الكارت كله بيعدّ لما تدوس عليه
class _DhikrPage extends StatelessWidget {
  final String kind;
  final ContentItem item;
  final int done;
  final ContentStore store;
  final VoidCallback onTap;
  const _DhikrPage(
      {required this.kind, required this.item, required this.done, required this.store, required this.onTap});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: item.shareText));
    Analytics.action(kind, 'copy');
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(S.t('content_copied'))));
    }
  }

  Future<void> _share(BuildContext context) async {
    Analytics.action(kind, 'share');
    final ok = await KashefNative.shareText(item.shareText);
    if (!ok && context.mounted) await _copy(context);
  }

  void _showSource(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(S.t('adhkar_takhreej'), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold)),
            const SizedBox(height: 8),
            SelectableText(item.reference,
                key: const ValueKey('adhkar_source_full'), style: const TextStyle(fontSize: 15, height: 1.8)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    final finished = done >= item.count;
    final fav = store.isFavorite(kind, item.id);
    final text = store.hideTashkeel ? stripTashkeel(item.text) : item.text;
    final muted = scheme.onSurface.withValues(alpha: 0.6);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: finished ? 0.62 : 1,
        child: Card(
          key: ValueKey('item_${item.id}'),
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
            side: BorderSide(color: AppColors.gold.withValues(alpha: dark ? 0.25 : 0.22)),
          ),
          child: Stack(children: [
            Column(children: [
              Expanded(
                child: InkWell(
                  key: ValueKey('page_tap_${item.id}'),
                  onTap: onTap,
                  child: LayoutBuilder(
                    builder: (context, box) => Scrollbar(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                        // الذكر القصير بيقف في نص الكارت، والطويل بيتسكرول
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: (box.maxHeight - 38).clamp(0, double.infinity)),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (item.count > 1)
                                  Center(
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 14),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.gold.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(S.repeatTimes(item.count),
                                          key: ValueKey('repeat_${item.id}'),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700, color: AppColors.gold, fontSize: 13)),
                                    ),
                                  ),
                                if (item.title.isNotEmpty) ...[
                                  Text(item.title,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold)),
                                  const SizedBox(height: 10),
                                ],
                                if (kind == 'evening' && item.eveningWording.isNotEmpty) ...[
                                  Container(
                                    key: ValueKey('evening_${item.id}'),
                                    margin: const EdgeInsets.only(bottom: 16),
                                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                                    decoration: BoxDecoration(
                                      color: AppColors.navy.withValues(alpha: dark ? 0.35 : 0.06),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: AppColors.navy.withValues(alpha: dark ? 0.6 : 0.18)),
                                    ),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                      Row(children: [
                                        Icon(Icons.nightlight_round,
                                            size: 16, color: dark ? AppColors.goldLight : AppColors.navy),
                                        const SizedBox(width: 6),
                                        Text(S.t('adhkar_evening_say'),
                                            style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                                color: dark ? AppColors.goldLight : AppColors.navy)),
                                      ]),
                                      for (final w in item.eveningWording)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 6),
                                          child: Text(store.hideTashkeel ? stripTashkeel(w) : w,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                  fontFamily: dhikrFont,
                                                  fontSize: (store.fontSize * 0.8).roundToDouble(),
                                                  height: 1.9,
                                                  color: scheme.onSurface)),
                                        ),
                                    ]),
                                  ),
                                ],
                                Text(
                                  text,
                                  key: ValueKey('dhikr_text_${item.id}'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: dhikrFont,
                                    fontSize: store.fontSize,
                                    height: 2.0,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                if (item.virtue.isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.gold.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.25)),
                                    ),
                                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      const Icon(Icons.auto_awesome, size: 16, color: AppColors.gold),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(item.virtue,
                                            style: TextStyle(
                                                fontSize: 14,
                                                height: 1.7,
                                                color: scheme.onSurface.withValues(alpha: 0.85))),
                                      ),
                                    ]),
                                  ),
                                ],
                                if (item.explanation.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  Text(item.explanation, style: const TextStyle(fontSize: 15, height: 1.8)),
                                ],
                              ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(children: [
                  const SizedBox(width: 8),
                  Expanded(
                    child: item.reference.isEmpty
                        ? const SizedBox.shrink()
                        : InkWell(
                            key: ValueKey('source_${item.id}'),
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _showSource(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(item.reference.replaceAll('\n', ' '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12.5, color: muted)),
                            ),
                          ),
                  ),
                  IconButton(
                    key: ValueKey('fav_${item.id}'),
                    tooltip: S.t('content_favorite'),
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          key: ValueKey(fav), color: fav ? Colors.redAccent : null),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      store.toggleFavorite(kind, item.id);
                    },
                  ),
                  IconButton(
                      tooltip: S.t('content_copy'),
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () => _copy(context)),
                  IconButton(
                      tooltip: S.t('content_share'),
                      icon: const Icon(Icons.share_rounded),
                      onPressed: () => _share(context)),
                ]),
              ),
            ]),
            // علامة «خلص» بتظهر بحركة لما الذكر يكمل
            PositionedDirectional(
              top: 12,
              end: 12,
              child: AnimatedScale(
                scale: finished ? 1 : 0,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutBack,
                child: Container(
                  key: ValueKey('done_badge_${item.id}'),
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 18),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// تحت: السابق، والعدّاد الكبير، والتالي
class _BottomControls extends StatelessWidget {
  final int done;
  final int count;
  final bool canPrev;
  final bool canNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onCount;
  const _BottomControls({
    required this.done,
    required this.count,
    required this.canPrev,
    required this.canNext,
    required this.onPrev,
    required this.onNext,
    required this.onCount,
  });

  @override
  Widget build(BuildContext context) {
    final left = (count - done).clamp(0, count);
    final finished = left == 0;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 6, 28, 14),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton.filledTonal(
            key: const ValueKey('adhkar_prev'),
            tooltip: S.t('adhkar_prev'),
            iconSize: 24,
            style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
            onPressed: canPrev ? onPrev : null,
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          Semantics(
            button: true,
            label: '${S.t('content_left')} $left',
            hint: S.t('adhkar_tap_hint'),
            child: GestureDetector(
              key: const ValueKey('adhkar_counter'),
              onTap: onCount,
              child: SizedBox(
                width: 112,
                height: 112,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold.withValues(alpha: 0.10)),
                  ),
                  SizedBox(
                    width: 104,
                    height: 104,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: count == 0 ? 0 : done / count),
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOut,
                      builder: (context, v, _) => CircularProgressIndicator(
                        value: v,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        color: AppColors.gold,
                        backgroundColor: AppColors.gold.withValues(alpha: 0.18),
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: finished
                            ? const [AppColors.gold, AppColors.goldLight]
                            : const [AppColors.navyDark, AppColors.navy],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (finished ? AppColors.gold : AppColors.navy).withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: finished
                          ? const Icon(Icons.check_rounded, key: ValueKey('done'), color: Colors.white, size: 42)
                          : Text('$left',
                              key: ValueKey('left_$left'),
                              style: TextStyle(
                                  fontSize: left > 99 ? 26 : 34, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          IconButton.filledTonal(
            key: const ValueKey('adhkar_next'),
            tooltip: S.t('adhkar_next'),
            iconSize: 24,
            style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
            onPressed: canNext ? onNext : null,
            icon: const Icon(Icons.arrow_forward_ios_rounded),
          ),
        ]),
      ),
    );
  }
}
