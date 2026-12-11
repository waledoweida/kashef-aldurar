import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import 'mushaf_screen.dart';
import 'quran_audio_screen.dart';
import 'recitation.dart';

/// القرآن الكريم في كارت واحد: تبويب «المصحف» للقراءة (ومنه تشغّل التلاوة والآية بتتلوّن)،
/// وتبويب «الاستماع» للقرّاء والتحميل. التبويب اللي المستخدم كان عليه بيتفتح المرة الجاية.
class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  static const _kTab = 'quran_tab';

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> with SingleTickerProviderStateMixin {
  TabController? _tabs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tabs != null) return;
    final prefs = AppScope.of(context).prefs;
    Recitation.instance.attach(prefs);
    final saved = (prefs.getInt(QuranScreen._kTab) ?? 0).clamp(0, 1);
    _tabs = TabController(length: 2, vsync: this, initialIndex: saved)
      ..addListener(() {
        final t = _tabs!;
        if (t.indexIsChanging) return;
        prefs.setInt(QuranScreen._kTab, t.index);
        Analytics.action('quran', t.index == 0 ? 'tab_read' : 'tab_listen');
      });
  }

  @override
  void dispose() {
    _tabs?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('f_quran')),
        actions: const [DownloadsButton()],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(
                key: const ValueKey('quran_tab_read'),
                icon: const Icon(Icons.menu_book_rounded),
                text: S.t('quran_tab_read')),
            Tab(
              key: const ValueKey('quran_tab_listen'),
              icon: const Icon(Icons.headphones_rounded),
              text: S.t('quran_tab_listen'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [MushafScreen(embedded: true), QuranAudioScreen(embedded: true)],
      ),
      bottomNavigationBar: const NowPlayingSlot(),
    );
  }
}
