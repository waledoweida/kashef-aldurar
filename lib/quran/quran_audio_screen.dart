import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/audio.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'downloads_screen.dart';
import 'recitation.dart';
import 'recitation_downloads.dart';
import 'reciters.dart';
import 'surahs.dart';

/// القرآن الكريم بالصوت: الـ 114 سورة، واختيار القارئ، وتحميل السورة للاستماع من غير نت.
/// فهرس السور جوه التطبيق، فالشاشة بتفتح من غير نت؛ النت محتاجينه بس للسور اللي لسه ماتحمّلتش.
class QuranAudioScreen extends StatefulWidget {
  /// true لما الشاشة تبقى تبويب «الاستماع» جوه QuranScreen: من غير شريط علوي ولا مشغّل تحت
  final bool embedded;
  const QuranAudioScreen({super.key, this.embedded = false});

  @override
  State<QuranAudioScreen> createState() => _QuranAudioScreenState();
}

class _QuranAudioScreenState extends State<QuranAudioScreen> {
  final rec = Recitation.instance;
  final dl = RecitationDownloads.instance;
  List<Surah>? _surahs = SurahIndex.cached;

  @override
  void initState() {
    super.initState();
    if (_surahs == null) {
      SurahIndex.load().then((s) {
        if (mounted) setState(() => _surahs = s);
      });
    }
    // بنعرف الملفات المحمّلة قبل ما القائمة تتبني، عشان علامة «متحمّلة» تظهر صح
    dl.ensureReady().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    rec.attach(AppScope.of(context).prefs);
  }

  Future<void> _pickReciter() async {
    final picked = await showModalBottomSheet<Reciter>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
          child: ListView(shrinkWrap: true, children: [
            ListTile(title: Text(S.t('quran_pick_reciter'), style: const TextStyle(fontWeight: FontWeight.w800))),
            for (final r in reciters)
              ListTile(
                key: ValueKey('reciter_${r.id}'),
                leading: Icon(
                  r.id == rec.reciter.id ? Icons.check_circle_rounded : Icons.person_rounded,
                  color: r.id == rec.reciter.id ? AppColors.gold : AppColors.textMuted,
                ),
                title: Text(S.isAr ? r.nameAr : r.nameEn),
                onTap: () => Navigator.pop(context, r),
              ),
          ]),
        ),
      ),
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      await rec.setReciter(picked);
    }
  }

  void _play(Surah s) {
    HapticFeedback.selectionClick();
    rec.playSurah(s);
  }

  @override
  Widget build(BuildContext context) {
    final surahs = _surahs;
    final Widget body = surahs == null
        ? const Center(child: CircularProgressIndicator())
        : ListenableBuilder(
            listenable: Listenable.merge([rec, dl]),
            builder: (context, _) {
              final last = rec.last;
              final showResume = !rec.active && last != null;
              // عناصر ثابتة فوق القائمة: القارئ، و«كمّل»، ورسالة النت لو التحميل وقف
              final header = <Widget>[
                _ReciterCard(reciter: rec.reciter, onTap: _pickReciter),
                if (showResume) _ResumeCard(last: last, onTap: rec.resume),
                if (dl.offline) const OfflineMessage(messageKey: 'quran_download_offline'),
              ];
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: header.length + surahs.length + 1,
                itemBuilder: (context, i) {
                  if (i < header.length) return header[i];
                  final k = i - header.length;
                  if (k == surahs.length) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(S.t('quran_sources'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    );
                  }
                  final s = surahs[k];
                  return _SurahTile(
                    surah: s,
                    reciter: rec.reciter,
                    playing: rec.active && rec.surah?.number == s.number,
                    download: dl.status(rec.reciter, s),
                    queued: dl.isQueued(rec.reciter, s.number),
                    canDownload: dl.rootDir != null,
                    onTap: () => _play(s),
                    onDownload: () => dl.enqueue(rec.reciter, s),
                    onCancel: () => dl.cancel(rec.reciter, s.number),
                  );
                },
              );
            },
          );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_quran')), actions: const [DownloadsButton()]),
      body: body,
      bottomNavigationBar: const NowPlayingSlot(),
    );
  }
}

/// زرار «التحميلات» اللي في الشريط العلوي
class DownloadsButton extends StatelessWidget {
  const DownloadsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        key: const ValueKey('quran_downloads'),
        tooltip: S.t('quran_downloads'),
        icon: const Icon(Icons.download_done_rounded),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecitationDownloadsScreen())),
      );
}

/// المشغّل اللي تحت: بيظهر بس لما فيه سورة شغالة
class NowPlayingSlot extends StatelessWidget {
  const NowPlayingSlot({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Recitation.instance,
        builder: (context, _) => Recitation.instance.surah == null ? const SizedBox.shrink() : const NowPlayingBar(),
      );
}

class _ReciterCard extends StatelessWidget {
  final Reciter reciter;
  final VoidCallback onTap;
  const _ReciterCard({required this.reciter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const ValueKey('quran_reciter'),
      color: AppColors.green,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 64,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: const CircleAvatar(
          backgroundColor: AppColors.greenDark,
          child: Icon(Icons.record_voice_over_rounded, color: AppColors.goldLight),
        ),
        title: Text(S.t('quran_reciter'), style: const TextStyle(color: AppColors.goldLight, fontSize: 13)),
        subtitle: Text(
          S.isAr ? reciter.nameAr : reciter.nameEn,
          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
        ),
        trailing: const Icon(Icons.expand_more_rounded, color: AppColors.goldLight),
        onTap: onTap,
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  final LastListen last;
  final VoidCallback onTap;
  const _ResumeCard({required this.last, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = SurahIndex.byNumber(last.surah);
    if (s == null) return const SizedBox.shrink();
    final playlist = surahPlaylist(s.number, s.ayahs, bismillahBefore: s.bismillahBefore);
    final at = playlist[last.index.clamp(0, playlist.length - 1)];
    final r = reciterById(last.reciterId);
    return Card(
      key: const ValueKey('quran_resume'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: AppColors.gold, width: 1.5),
      ),
      child: ListTile(
        minTileHeight: 64,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: const Icon(Icons.history_rounded, color: AppColors.gold, size: 32),
        title: Text(S.t('quran_resume'), style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${s.name} • ${ayahLabel(at)} • ${S.isAr ? r.nameAr : r.nameEn}'),
        trailing: const Icon(Icons.play_circle_fill_rounded, color: AppColors.gold, size: 40),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  final Surah surah;
  final Reciter reciter;
  final bool playing;
  final SurahDownload download;
  final bool queued;
  final bool canDownload;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback onCancel;

  const _SurahTile({
    required this.surah,
    required this.reciter,
    required this.playing,
    required this.download,
    required this.queued,
    required this.canDownload,
    required this.onTap,
    required this.onDownload,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final type = S.t(surah.meccan ? 'quran_meccan' : 'quran_medinan');
    return Card(
      key: ValueKey('surah_${surah.number}'),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: playing ? const BorderSide(color: AppColors.gold, width: 2) : BorderSide.none,
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            minTileHeight: 64,
            contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            leading: CircleAvatar(
              backgroundColor: playing ? AppColors.gold : AppColors.green,
              child: playing
                  ? const Icon(Icons.graphic_eq_rounded, color: Colors.white)
                  : FittedBox(
                      child: Text('${surah.number}',
                          style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w800)),
                    ),
            ),
            title: Text(surah.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            subtitle: Text('${S.ayahCount(surah.ayahs)} • $type'),
            trailing: canDownload ? _downloadButton() : null,
            onTap: onTap,
          ),
          if (queued) DownloadLine(progress: download.total == 0 ? null : download.progress),
        ]),
      ),
    );
  }

  Widget _downloadButton() {
    if (download.complete) {
      return IconButton(
        tooltip: S.t('quran_downloaded'),
        onPressed: null,
        icon: const Icon(Icons.offline_pin_rounded, color: AppColors.gold),
      );
    }
    if (queued) {
      return IconButton(
        key: ValueKey('cancel_${surah.number}'),
        tooltip: S.t('quran_cancel_download'),
        onPressed: onCancel,
        icon: const Icon(Icons.close_rounded),
      );
    }
    return IconButton(
      key: ValueKey('download_${surah.number}'),
      tooltip: S.t('quran_download'),
      onPressed: () {
        HapticFeedback.selectionClick();
        onDownload();
      },
      icon: const Icon(Icons.download_rounded, color: AppColors.green),
    );
  }
}

/// المشغّل تحت الشاشة: اسم السورة والقارئ والآية، والتالي والسابق والتكرار ومؤقّت النوم
class NowPlayingBar extends StatefulWidget {
  const NowPlayingBar({super.key});

  @override
  State<NowPlayingBar> createState() => _NowPlayingBarState();
}

class _NowPlayingBarState extends State<NowPlayingBar> {
  final rec = Recitation.instance;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // الدقايق الفاضلة في مؤقّت النوم بتتحدّث كل نص دقيقة
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && rec.sleepAt != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _pickSleep() async {
    final choice = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(S.t('quran_sleep'), style: const TextStyle(fontWeight: FontWeight.w800))),
          for (final m in Recitation.sleepChoices)
            ListTile(
              leading: const Icon(Icons.bedtime_rounded),
              title: Text('$m ${S.t('quran_minutes')}'),
              onTap: () => Navigator.pop(context, m),
            ),
          ListTile(
            leading: const Icon(Icons.timer_off_rounded),
            title: Text(S.t('quran_sleep_off')),
            onTap: () => Navigator.pop(context, 0),
          ),
        ]),
      ),
    );
    if (choice != null) rec.setSleep(choice == 0 ? null : choice);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ListenableBuilder(
      listenable: rec,
      builder: (context, _) {
        final s = rec.surah;
        if (s == null) return const SizedBox.shrink();
        final cur = rec.current;
        final r = rec.reciter;
        final failed = rec.status == RecitationStatus.error;
        final loading = rec.status == RecitationStatus.loading;
        final playing = rec.status == RecitationStatus.playing;
        final sleepAt = rec.sleepAt;
        final sleepLeft =
            sleepAt == null ? null : (sleepAt.difference(DateTime.now()).inSeconds / 60).ceil().clamp(1, 999);
        return Material(
          key: const ValueKey('now_playing'),
          color: dark ? const Color(0xFF1C2420) : Colors.white,
          elevation: 8,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(cardRadius))),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                      Text(
                        [
                          S.isAr ? r.nameAr : r.nameEn,
                          if (cur != null) ayahLabel(cur),
                          if (sleepLeft != null) '${S.t('quran_sleep_left')} $sleepLeft ${S.t('quran_minutes')}',
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    ]),
                  ),
                  IconButton(
                    tooltip: S.t('quran_close'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: rec.stop,
                  ),
                ]),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: rec.length == 0 ? 0 : (rec.index + 1) / rec.length,
                  color: AppColors.gold,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                ),
                if (failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      S.t(KashefAudio.instance == null ? 'audio_unavailable' : 'quran_play_failed'),
                      key: const ValueKey('quran_play_failed'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  IconButton(
                    tooltip: S.t('quran_repeat'),
                    isSelected: rec.repeat,
                    icon: const Icon(Icons.repeat_rounded),
                    selectedIcon: const Icon(Icons.repeat_one_rounded, color: AppColors.gold),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      rec.toggleRepeat();
                    },
                  ),
                  IconButton(
                    tooltip: S.t('quran_prev'),
                    // أيقونات التالي والسابق مابتتقلبش لوحدها مع العربي، فبنبدّلها عشان السهم يشاور صح
                    icon: Icon(rtl ? Icons.skip_next_rounded : Icons.skip_previous_rounded, size: 32),
                    onPressed: rec.previous,
                  ),
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: loading
                        ? const Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 3))
                        : IconButton.filled(
                            key: const ValueKey('quran_play_pause'),
                            tooltip: S.t(playing ? 'quran_pause' : 'quran_play'),
                            style: IconButton.styleFrom(backgroundColor: AppColors.gold),
                            icon: Icon(
                              failed
                                  ? Icons.refresh_rounded
                                  : (playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                              color: Colors.white,
                              size: 36,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              rec.togglePause();
                            },
                          ),
                  ),
                  IconButton(
                    tooltip: S.t('quran_next'),
                    icon: Icon(rtl ? Icons.skip_previous_rounded : Icons.skip_next_rounded, size: 32),
                    onPressed: s.number < SurahIndex.count ? rec.next : null,
                  ),
                  IconButton(
                    tooltip: S.t('quran_sleep'),
                    isSelected: sleepAt != null,
                    icon: const Icon(Icons.bedtime_outlined),
                    selectedIcon: const Icon(Icons.bedtime_rounded, color: AppColors.gold),
                    onPressed: _pickSleep,
                  ),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }
}
