import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'adhkar_screen.dart';
import 'content.dart';
import 'content_widgets.dart';

/// حصن المسلم، والأربعون النووية، وفضائل الأعمال، والدين الإسلامي: كلهم كتاب ← أبواب ← عناصر.
/// الفرق بينهم في حاجات صغيرة بتتحدد هنا.
class BookOptions {
  /// عدّاد للعناصر اللي ليها تكرار (حصن المسلم)
  final bool counters;

  /// علامة على كل عنصر (الأربعون النووية: «اتحفظ»)
  final String? itemMark;
  final String? itemMarkLabelKey;

  /// علامة «خلصت الباب» (الدين الإسلامي)
  final bool sectionDone;
  const BookOptions({this.counters = false, this.itemMark, this.itemMarkLabelKey, this.sectionDone = false});

  static const forBook = {
    'hisn': BookOptions(counters: true),
    'nawawi': BookOptions(itemMark: 'memorized', itemMarkLabelKey: 'content_memorized'),
  };
}

const sectionDoneKind = 'done';

class BookScreen extends StatefulWidget {
  final String bookId;
  const BookScreen({super.key, required this.bookId});

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  final _search = TextEditingController();
  bool _searching = false;
  String _query = '';
  bool _reportedSearch = false;

  BookOptions get _opts => BookOptions.forBook[widget.bookId] ?? const BookOptions();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
        _searching = !_searching;
        if (!_searching) {
          _search.clear();
          _query = '';
        }
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                key: const ValueKey('book_search'),
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(hintText: S.t('content_search'), border: InputBorder.none),
                onChanged: (v) {
                  if (!_reportedSearch && v.trim().isNotEmpty) {
                    _reportedSearch = true;
                    Analytics.action(widget.bookId, 'search');
                  }
                  setState(() => _query = v);
                },
              )
            : Text(S.t('f_${widget.bookId}')),
        actions: [
          IconButton(
            key: const ValueKey('book_search_toggle'),
            tooltip: S.t('content_search'),
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: _toggleSearch,
          ),
          IconButton(
            key: const ValueKey('book_favorites'),
            tooltip: S.t('content_favorites'),
            icon: const Icon(Icons.star_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => FavoritesScreen(bookId: widget.bookId, options: _opts),
            )),
          ),
        ],
      ),
      body: ContentLoader(
        bookId: widget.bookId,
        builder: (context, book) {
          if (_query.trim().isNotEmpty) return _Results(book: book, query: _query, options: _opts);
          // كتاب بباب واحد (زي الأربعين) بيعرض العناصر على طول
          if (book.sections.length == 1) {
            return _ItemList(
                bookId: book.id, section: book.sections.first, options: _opts, footer: SourceFooter(book: book));
          }
          return _SectionList(book: book, options: _opts);
        },
      ),
    );
  }
}

class _SectionList extends StatelessWidget {
  final ContentBook book;
  final BookOptions options;
  const _SectionList({required this.book, required this.options});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).content;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final doneSet = options.sectionDone ? store.marked(book.id, sectionDoneKind) : const <String>{};
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: book.sections.length + 1,
          itemBuilder: (context, i) {
            if (i == book.sections.length) return SourceFooter(book: book);
            final s = book.sections[i];
            final done = doneSet.contains(s.id);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                key: ValueKey('section_${s.id}'),
                minVerticalPadding: 14,
                leading: CircleAvatar(
                  backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                  child: done
                      ? const Icon(Icons.check_rounded, color: AppColors.gold)
                      : Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(S.itemCount(s.items.length)),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  // الأبواب اللي فيها أذكار بعدّاد (حصن المسلم) بتتقرا زي أذكار الصباح: دعاء في الصفحة
                  builder: (_) => options.counters
                      ? AdhkarReader(kind: book.id, book: book, section: s)
                      : SectionScreen(bookId: book.id, section: s, options: options),
                )),
              ),
            );
          },
        );
      },
    );
  }
}

class SectionScreen extends StatelessWidget {
  final String bookId;
  final ContentSection section;
  final BookOptions options;
  const SectionScreen({super.key, required this.bookId, required this.section, required this.options});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(section.title)),
      body: _ItemList(bookId: bookId, section: section, options: options),
    );
  }
}

class _ItemList extends StatelessWidget {
  final String bookId;
  final ContentSection section;
  final BookOptions options;
  final Widget? footer;
  const _ItemList({required this.bookId, required this.section, required this.options, this.footer});

  @override
  Widget build(BuildContext context) {
    final items = section.items;
    final extra = (options.sectionDone ? 1 : 0) + (footer != null ? 1 : 0);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length + extra,
      itemBuilder: (context, i) {
        if (i < items.length) {
          return ContentItemCard(
            bookId: bookId,
            item: items[i],
            counter: options.counters && items[i].count > 1,
            markKind: options.itemMark,
            markLabel: options.itemMarkLabelKey == null ? null : S.t(options.itemMarkLabelKey!),
          );
        }
        if (options.sectionDone && i == items.length) return _SectionDoneButton(bookId: bookId, section: section);
        return footer!;
      },
    );
  }
}

class _SectionDoneButton extends StatelessWidget {
  final String bookId;
  final ContentSection section;
  const _SectionDoneButton({required this.bookId, required this.section});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).content;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final done = store.isMarked(bookId, sectionDoneKind, section.id);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: done
              ? OutlinedButton.icon(
                  key: const ValueKey('section_done'),
                  onPressed: () => store.setMarked(bookId, sectionDoneKind, section.id, false),
                  icon: const Icon(Icons.check_circle_rounded, color: AppColors.gold),
                  label: Text(S.t('content_section_finished')),
                )
              : FilledButton.icon(
                  key: const ValueKey('section_done'),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    store.setMarked(bookId, sectionDoneKind, section.id, true);
                  },
                  icon: const Icon(Icons.done_all_rounded),
                  label: Text(S.t('content_section_done')),
                ),
        );
      },
    );
  }
}

class _Results extends StatelessWidget {
  final ContentBook book;
  final String query;
  final BookOptions options;
  const _Results({required this.book, required this.query, required this.options});

  @override
  Widget build(BuildContext context) {
    final hits = searchBook(book, query);
    if (hits.isEmpty) {
      return Center(
        key: const ValueKey('search_empty'),
        child: Padding(padding: const EdgeInsets.all(32), child: Text(S.t('content_no_results'))),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: hits.length,
      itemBuilder: (context, i) {
        final h = hits[i];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (h.section.title.isNotEmpty && (i == 0 || hits[i - 1].section != h.section))
            Padding(
              padding: const EdgeInsets.only(bottom: 6, top: 4),
              child: Text(h.section.title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold)),
            ),
          ContentItemCard(
            bookId: book.id,
            item: h.item,
            counter: options.counters && h.item.count > 1,
            markKind: options.itemMark,
            markLabel: options.itemMarkLabelKey == null ? null : S.t(options.itemMarkLabelKey!),
          ),
        ]);
      },
    );
  }
}

class FavoritesScreen extends StatelessWidget {
  final String bookId;
  final BookOptions options;
  const FavoritesScreen({super.key, required this.bookId, this.options = const BookOptions()});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).content;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('content_favorites'))),
      body: ContentLoader(
        bookId: bookId,
        builder: (context, book) => ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final items = [
              for (final i in book.allItems)
                if (store.isFavorite(bookId, i.id)) i
            ];
            if (items.isEmpty) {
              return Center(
                key: const ValueKey('favorites_empty'),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(S.t('content_no_favorites'), textAlign: TextAlign.center),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: items.length,
              itemBuilder: (context, i) => ContentItemCard(
                bookId: bookId,
                item: items[i],
                counter: options.counters && items[i].count > 1,
                markKind: options.itemMark,
                markLabel: options.itemMarkLabelKey == null ? null : S.t(options.itemMarkLabelKey!),
              ),
            );
          },
        ),
      ),
    );
  }
}
