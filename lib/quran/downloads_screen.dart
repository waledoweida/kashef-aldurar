import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import 'recitation_downloads.dart';
import 'reciters.dart';
import 'surahs.dart';

/// صفحة التحميلات: المساحة اللي التلاوات واخداها، والسور المحمّلة لكل قارئ، ومسحها.
class RecitationDownloadsScreen extends StatefulWidget {
  const RecitationDownloadsScreen({super.key});

  @override
  State<RecitationDownloadsScreen> createState() => _RecitationDownloadsScreenState();
}

class _RecitationDownloadsScreenState extends State<RecitationDownloadsScreen> {
  final dl = RecitationDownloads.instance;
  Map<String, int> _bytes = {};
  int _total = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await SurahIndex.load();
    await dl.ensureReady();
    final bytes = <String, int>{for (final r in reciters) r.id: await dl.usedBytes(r)};
    final total = await dl.usedBytes();
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _total = total;
      _loaded = true;
    });
  }

  static String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  Future<bool> _confirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(S.t('quran_delete_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(S.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(S.t('quran_delete'))),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final surahs = SurahIndex.cached ?? const <Surah>[];
    final withFiles = reciters.where((r) => (_bytes[r.id] ?? 0) > 0).toList();
    return Scaffold(
      appBar: AppBar(title: Text(S.t('quran_downloads'))),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                color: AppColors.green,
                child: ListTile(
                  minTileHeight: 64,
                  leading: const Icon(Icons.sd_storage_rounded, color: AppColors.goldLight),
                  title: Text(S.t('quran_used_space'), style: const TextStyle(color: AppColors.goldLight)),
                  subtitle: Text(_mb(_total),
                      key: const ValueKey('downloads_total'),
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              ),
              if (withFiles.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(S.t('quran_downloads_empty'), textAlign: TextAlign.center),
                ),
              for (final r in withFiles) _reciterCard(r, surahs),
            ]),
    );
  }

  Widget _reciterCard(Reciter r, List<Surah> surahs) {
    final saved = dl.completeSurahs(r, surahs);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        title: Text(S.isAr ? r.nameAr : r.nameEn, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${saved.length} ${S.t('quran_surahs_saved')} • ${_mb(_bytes[r.id] ?? 0)}'),
        children: [
          for (final s in saved)
            ListTile(
              title: Text(s.name),
              subtitle: Text(S.ayahCount(s.ayahs)),
              trailing: IconButton(
                tooltip: S.t('quran_delete'),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  if (!await _confirm()) return;
                  await dl.deleteSurah(r, s);
                  await _refresh();
                },
              ),
            ),
          ListTile(
            leading: Icon(Icons.delete_sweep_rounded, color: Theme.of(context).colorScheme.error),
            title: Text(S.t('quran_delete_reciter')),
            onTap: () async {
              if (!await _confirm()) return;
              await dl.deleteReciter(r);
              await _refresh();
            },
          ),
        ],
      ),
    );
  }
}
