import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../theme.dart';
import 'content.dart';
import 'content_store.dart';

/// بتحمّل الكتاب مرة واحدة، وتعرض «المحتوى بيتجهّز» لو ملفه لسه فاضي
class ContentLoader extends StatefulWidget {
  final String bookId;
  final Widget Function(BuildContext context, ContentBook book) builder;

  /// لو الشاشة بتبني الـ Scaffold بتاعها جوّه builder، دي بتلفّ حالات التحميل والفراغ
  final Widget Function(Widget child)? wrap;
  const ContentLoader({super.key, required this.bookId, required this.builder, this.wrap});

  @override
  State<ContentLoader> createState() => _ContentLoaderState();
}

class _ContentLoaderState extends State<ContentLoader> {
  late Future<ContentBook> _future;

  @override
  void initState() {
    super.initState();
    _future = ContentRepo.load(widget.bookId);
  }

  @override
  Widget build(BuildContext context) {
    final wrap = widget.wrap ?? (Widget c) => c;
    final cached = ContentRepo.cached(widget.bookId);
    if (cached != null) return cached.isEmpty ? wrap(const EmptyContent()) : widget.builder(context, cached);
    return FutureBuilder<ContentBook>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return wrap(const EmptyContent());
        final book = snap.data;
        if (book == null) return wrap(const Center(child: CircularProgressIndicator()));
        return book.isEmpty ? wrap(const EmptyContent()) : widget.builder(context, book);
      },
    );
  }
}

/// النصوص الشرعية مابتتكتبش من الذاكرة: لحد ما تتنقل من مصدرها، الشاشة بتقول كده بوضوح
class EmptyContent extends StatelessWidget {
  const EmptyContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const ValueKey('content_empty'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.auto_stories_rounded, size: 72, color: AppColors.gold),
          const SizedBox(height: 16),
          Text(S.t('content_preparing'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(S.t('content_preparing_sub'),
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
        ]),
      ),
    );
  }
}

/// عدّاد دايرة: كل ضغطة بتنقّص الباقي، والحلقة الدهبي بتكمل
class DhikrCounter extends StatelessWidget {
  final int done;
  final int target;
  final VoidCallback onTap;
  final Key? tapKey;
  const DhikrCounter({super.key, required this.done, required this.target, required this.onTap, this.tapKey});

  @override
  Widget build(BuildContext context) {
    final left = (target - done).clamp(0, target);
    final finished = left == 0;
    return Semantics(
      button: true,
      label: '${S.t('content_left')} $left',
      child: InkResponse(
        key: tapKey,
        onTap: finished ? null : onTap,
        radius: 40,
        child: SizedBox(
          width: 64,
          height: 64,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: target == 0 ? 0 : done / target,
                strokeWidth: 5,
                color: AppColors.gold,
                backgroundColor: AppColors.gold.withValues(alpha: 0.15),
              ),
            ),
            finished
                ? const Icon(Icons.check_rounded, color: AppColors.gold, size: 30)
                : Text('$left', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ),
      ),
    );
  }
}

/// كارت عنصر واحد: النص بخط كبير، والفضل، والمصدر، وأزرار المفضّلة والنسخ والمشاركة.
/// الأذكار اللي ليها تكرار بيبان معاها العدّاد.
class ContentItemCard extends StatelessWidget {
  final String bookId;
  final ContentItem item;
  final bool counter;

  /// علامة إضافية زي «اتحفظ» أو null
  final String? markKind;
  final String? markLabel;
  const ContentItemCard({
    super.key,
    required this.bookId,
    required this.item,
    this.counter = false,
    this.markKind,
    this.markLabel,
  });

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: item.shareText));
    Analytics.action(bookId, 'copy');
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(S.t('content_copied'))));
    }
  }

  Future<void> _share(BuildContext context) async {
    Analytics.action(bookId, 'share');
    final ok = await KashefNative.shareText(item.shareText);
    if (!ok && context.mounted) await _copy(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).content;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final done = store.done(bookId, item.id);
        final finished = counter && done >= item.count;
        final fav = store.isFavorite(bookId, item.id);
        final muted = Theme.of(context).brightness == Brightness.dark ? Colors.white60 : AppColors.textMuted;
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 250),
          opacity: finished ? 0.55 : 1,
          child: Card(
            key: ValueKey('item_${item.id}'),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (item.title.isNotEmpty) ...[
                  Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold)),
                  const SizedBox(height: 8),
                ],
                SelectableText(item.text, style: const TextStyle(fontFamily: dhikrFont, fontSize: 22, height: 1.9)),
                if (item.virtue.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(item.virtue, style: TextStyle(fontSize: 14, height: 1.7, color: muted)),
                ],
                if (item.explanation.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(item.explanation, style: const TextStyle(fontSize: 15, height: 1.8)),
                ],
                if (item.source.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(item.source, style: TextStyle(fontSize: 12, color: muted)),
                ],
                const SizedBox(height: 4),
                Row(children: [
                  if (counter && item.count > 1) ...[
                    DhikrCounter(
                      tapKey: ValueKey('count_${item.id}'),
                      done: done,
                      target: item.count,
                      onTap: () => _tapCounter(store),
                    ),
                    const SizedBox(width: 8),
                  ] else if (counter)
                    // Flexible عشان الكلمة لو طولت على موبايل ضيق تتقص بدل ما الصف يطلع برّه الشاشة
                    Flexible(
                      child: TextButton.icon(
                        key: ValueKey('count_${item.id}'),
                        onPressed: finished ? null : () => _tapCounter(store),
                        icon: Icon(finished ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded),
                        label:
                            Text(S.t(finished ? 'content_done' : 'content_mark_read'), overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  if (markKind != null)
                    Flexible(
                      child: FilterChip(
                        key: ValueKey('mark_${item.id}'),
                        label: Text(markLabel ?? '', overflow: TextOverflow.ellipsis),
                        selected: store.isMarked(bookId, markKind!, item.id),
                        selectedColor: AppColors.gold.withValues(alpha: 0.25),
                        onSelected: (v) => store.setMarked(bookId, markKind!, item.id, v),
                      ),
                    ),
                  const Spacer(),
                  IconButton(
                    key: ValueKey('fav_${item.id}'),
                    tooltip: S.t('content_favorite'),
                    icon:
                        Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: fav ? AppColors.gold : null),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      store.toggleFavorite(bookId, item.id);
                    },
                  ),
                  IconButton(
                    tooltip: S.t('content_copy'),
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () => _copy(context),
                  ),
                  IconButton(
                    tooltip: S.t('content_share'),
                    icon: const Icon(Icons.share_rounded),
                    onPressed: () => _share(context),
                  ),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }

  Future<void> _tapCounter(ContentStore store) async {
    final finished = await store.tap(bookId, item.id, item.count);
    if (finished) {
      HapticFeedback.mediumImpact();
      Analytics.action(bookId, 'item_done');
    } else {
      HapticFeedback.selectionClick();
    }
  }
}

/// سطر المصدر تحت أي كتاب
class SourceFooter extends StatelessWidget {
  final ContentBook book;
  const SourceFooter({super.key, required this.book});

  @override
  Widget build(BuildContext context) {
    if (book.source.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text('${S.t('content_source')} ${book.source}',
          textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
    );
  }
}
