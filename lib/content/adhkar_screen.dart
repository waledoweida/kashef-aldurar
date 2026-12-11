import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'content.dart';
import 'content_widgets.dart';

/// أذكار الصباح أو المساء: كارت لكل ذكر وعدّاد، وشريط تقدّم فوق بيتصفّر كل يوم
class AdhkarScreen extends StatelessWidget {
  /// morning أو evening
  final String kind;
  const AdhkarScreen({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final store = state.content;
    final prayer = state.prayer;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('f_$kind')),
        actions: [
          ListenableBuilder(
            listenable: prayer,
            builder: (context, _) {
              final on = prayer.adhkarAlert(kind);
              return IconButton(
                key: const ValueKey('adhkar_alert'),
                tooltip: S.t('adhkar_remind'),
                icon: Icon(on ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                    color: on ? AppColors.gold : null),
                onPressed: () async {
                  await prayer.setAdhkarAlert(kind, !on);
                  if (!on) Analytics.action(kind, 'reminder_on');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                          content: Text(on ? S.t('adhkar_remind_off') : '${S.t('adhkar_remind_on')}: ${S.t('adhkar_remind_${kind}_sub')}')));
                  }
                },
              );
            },
          ),
          IconButton(
            key: const ValueKey('adhkar_reset'),
            tooltip: S.t('content_reset'),
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => store.resetToday(kind),
          ),
        ],
      ),
      body: ContentLoader(
        bookId: kind,
        builder: (context, book) => _AdhkarList(kind: kind, book: book),
      ),
    );
  }
}

class _AdhkarList extends StatefulWidget {
  final String kind;
  final ContentBook book;
  const _AdhkarList({required this.kind, required this.book});

  @override
  State<_AdhkarList> createState() => _AdhkarListState();
}

class _AdhkarListState extends State<_AdhkarList> {
  bool _reported = false;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).content;
    final items = widget.book.allItems.toList();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final finished = items.where((i) => store.done(widget.kind, i.id) >= i.count).length;
        final all = finished == items.length;
        if (all && !_reported) {
          _reported = true;
          Analytics.action(widget.kind, 'complete');
        } else if (!all) {
          _reported = false;
        }
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(children: [
              LinearProgressIndicator(
                key: const ValueKey('adhkar_progress'),
                value: items.isEmpty ? 0 : finished / items.length,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                color: AppColors.gold,
                backgroundColor: AppColors.gold.withValues(alpha: 0.15),
              ),
              const SizedBox(height: 6),
              Text(all ? S.t('content_all_done') : '$finished / ${items.length}',
                  key: const ValueKey('adhkar_count'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: items.length + 1,
              itemBuilder: (context, i) => i == items.length
                  ? SourceFooter(book: widget.book)
                  : ContentItemCard(bookId: widget.kind, item: items[i], counter: true),
            ),
          ),
        ]);
      },
    );
  }
}
