import 'dart:io';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/file_store.dart';
import '../services/native.dart';
import '../theme.dart';
import 'library.dart';

/// مكتبة الكتب: القائمة من GitHub Pages، والكتاب بيتحمّل مرة وبعد كده يشتغل من غير نت
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  LibraryStore? _store;
  LibraryCatalog? _catalog;
  String _category = '';
  String _query = '';
  bool _favOnly = false;
  bool _searching = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_store == null) {
      final prefs = AppScope.of(context).prefs;
      _store = LibraryStore(prefs)..addListener(_changed);
      // اللي محفوظ يظهر على طول، والجديد من النت يحل محله لما يوصل
      final cached = LibraryRepo.cached(prefs);
      if (cached.books.isNotEmpty) _catalog = cached;
      LibraryRepo.load(prefs).then((c) {
        if (mounted) setState(() => _catalog = c);
      });
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _store?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = _store!;
    final catalog = _catalog;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('f_library')),
        actions: [
          IconButton(
            key: const ValueKey('lib_search_toggle'),
            tooltip: S.t('content_search'),
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) _query = '';
            }),
          ),
          IconButton(
            key: const ValueKey('lib_fav_filter'),
            tooltip: S.t('content_favorites'),
            icon: Icon(_favOnly ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: AppColors.gold),
            onPressed: () => setState(() => _favOnly = !_favOnly),
          ),
        ],
      ),
      body: catalog == null
          ? const Center(child: CircularProgressIndicator())
          : catalog.books.isEmpty
              ? const _EmptyLibrary()
              : _list(catalog, store),
    );
  }

  Widget _list(LibraryCatalog catalog, LibraryStore store) {
    final books = catalog.filter(category: _category, query: _query, only: _favOnly ? store.favorites : null);
    final cats = catalog.categories;
    return ListView(
      key: const ValueKey('lib_list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        if (_searching)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              key: const ValueKey('lib_search'),
              autofocus: true,
              decoration: InputDecoration(
                hintText: S.t('content_search'),
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
        if (cats.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(spacing: 8, runSpacing: 4, children: [
              ChoiceChip(
                key: const ValueKey('lib_cat_all'),
                label: Text(S.t('lib_all')),
                selected: _category.isEmpty,
                onSelected: (_) => setState(() => _category = ''),
              ),
              for (final c in cats)
                ChoiceChip(
                  key: ValueKey('lib_cat_$c'),
                  label: Text(c),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ]),
          ),
        if (books.isEmpty)
          Padding(
            key: const ValueKey('lib_no_results'),
            padding: const EdgeInsets.all(32),
            child: Text(S.t(_favOnly && _query.isEmpty ? 'content_no_favorites' : 'content_no_results'),
                textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
          ),
        for (final b in books) _BookCard(key: ValueKey('book_${b.id}'), book: b, store: store),
      ],
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const ValueKey('lib_empty'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.local_library_rounded, size: 72, color: AppColors.gold),
          const SizedBox(height: 16),
          Text(S.t('lib_empty'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(S.t('lib_empty_sub'),
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _BookCard extends StatefulWidget {
  final LibraryBook book;
  final LibraryStore store;
  const _BookCard({super.key, required this.book, required this.store});

  @override
  State<_BookCard> createState() => _BookCardState();
}

class _BookCardState extends State<_BookCard> {
  File? _file;
  bool _checked = false;
  bool _downloading = false;
  double? _progress;

  LibraryBook get b => widget.book;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    File? f;
    try {
      f = await LibraryFiles.cached(b);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _file = f;
        _checked = true;
      });
    }
  }

  void _snack(String key) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(S.t(key))));
  }

  Future<void> _download() async {
    setState(() {
      _downloading = true;
      _progress = null;
    });
    Analytics.action('library', 'download');
    try {
      final f = await LibraryFiles.download(b, onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      });
      if (mounted) setState(() => _file = f);
    } on FileStoreOffline {
      if (mounted) _snack('lib_offline');
    } catch (_) {
      if (mounted) _snack('lib_failed');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _open() async {
    final f = _file;
    if (f == null) return;
    Analytics.action('library', 'open');
    if (b.isText) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TextBookScreen(book: b, file: f, store: widget.store)));
      return;
    }
    final ok = await KashefNative.openFile(f.path);
    if (!ok && mounted) _snack('lib_no_pdf_app');
  }

  Future<void> _delete() async {
    await LibraryFiles.delete(b);
    if (mounted) setState(() => _file = null);
    if (mounted) _snack('lib_deleted');
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final fav = store.isFavorite(b.id);
    final read = store.isRead(b.id);
    final meta = [
      if (b.author.isNotEmpty) b.author,
      if (formatSize(b.size).isNotEmpty) formatSize(b.size),
      b.isText ? S.t('lib_text') : 'PDF',
    ].join('  •  ');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(meta, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
            IconButton(
              key: ValueKey('lib_fav_${b.id}'),
              tooltip: S.t('content_favorite'),
              icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: AppColors.gold),
              onPressed: () => store.toggleFavorite(b.id),
            ),
          ]),
          if (b.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(b.description),
          ],
          if (b.source.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${S.t('content_source')}: ${b.source}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
          if (_downloading) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(key: ValueKey('lib_progress_${b.id}'), value: _progress),
          ],
          const SizedBox(height: 4),
          Wrap(spacing: 4, runSpacing: 0, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (_checked && _file == null)
              TextButton.icon(
                key: ValueKey('lib_dl_${b.id}'),
                onPressed: _downloading ? null : _download,
                icon: const Icon(Icons.download_rounded),
                label: Text(S.t('lib_download')),
              ),
            if (_file != null) ...[
              FilledButton.icon(
                key: ValueKey('lib_open_${b.id}'),
                onPressed: _open,
                icon: const Icon(Icons.menu_book_rounded),
                label: Text(S.t('lib_open')),
              ),
              IconButton(
                key: ValueKey('lib_del_${b.id}'),
                tooltip: S.t('lib_delete'),
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
            FilterChip(
              key: ValueKey('lib_read_${b.id}'),
              label: Text(S.t('lib_read')),
              selected: read,
              onSelected: (_) => store.toggleRead(b.id),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// قارئ الكتب النصية: بيفتكر وقفت فين
class TextBookScreen extends StatefulWidget {
  final LibraryBook book;
  final File file;
  final LibraryStore store;
  const TextBookScreen({super.key, required this.book, required this.file, required this.store});

  @override
  State<TextBookScreen> createState() => _TextBookScreenState();
}

class _TextBookScreenState extends State<TextBookScreen> {
  final _scroll = ScrollController();
  String? _text;
  double _fontSize = 20;

  @override
  void initState() {
    super.initState();
    widget.file.readAsString().then((t) {
      if (!mounted) return;
      setState(() => _text = t);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        final max = _scroll.position.maxScrollExtent;
        _scroll.jumpTo((widget.store.position(widget.book.id) * max).clamp(0, max));
      });
    }).catchError((_) {
      if (mounted) setState(() => _text = '');
    });
  }

  @override
  void dispose() {
    if (_scroll.hasClients) {
      final max = _scroll.position.maxScrollExtent;
      widget.store.setPosition(widget.book.id, max <= 0 ? 0 : _scroll.offset / max);
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.title),
        actions: [
          IconButton(
            key: const ValueKey('reader_smaller'),
            tooltip: S.t('lib_smaller'),
            icon: const Icon(Icons.text_decrease_rounded),
            onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(14, 34)),
          ),
          IconButton(
            key: const ValueKey('reader_bigger'),
            tooltip: S.t('lib_bigger'),
            icon: const Icon(Icons.text_increase_rounded),
            onPressed: () => setState(() => _fontSize = (_fontSize + 2).clamp(14, 34)),
          ),
        ],
      ),
      body: _text == null
          ? const Center(child: CircularProgressIndicator())
          : Scrollbar(
              controller: _scroll,
              child: SingleChildScrollView(
                key: const ValueKey('reader_scroll'),
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                child: SelectableText(_text!, key: const ValueKey('reader_text'), style: TextStyle(fontSize: _fontSize, height: 1.8)),
              ),
            ),
    );
  }
}
