import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/audio.dart';
import '../services/remote_settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// إذاعة القرآن الكريم: بث مباشر، فمحتاجة نت بطبيعتها.
/// لو النت مش موجود بتظهر رسالة واضحة، وباقي التطبيق بيفضل شغال عادي.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  String? _currentId;
  bool _failed = false;
  StreamSubscription<Object>? _errors;

  @override
  void initState() {
    super.initState();
    // البث ممكن يقف في النص (النت فصل أو الرابط اتغيّر): نعرض الرسالة بدل ما الزرار يفضل شغال
    _errors = KashefAudio.instance?.errors.listen((_) {
      if (mounted && _currentId != null && KashefAudio.instance?.owner == 'radio') setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _errors?.cancel();
    super.dispose();
  }

  Future<void> _play(RadioStation st) async {
    final audio = KashefAudio.instance;
    setState(() {
      _currentId = st.id;
      _failed = false;
    });
    if (audio == null) {
      setState(() => _failed = true);
      return;
    }
    try {
      await audio.playSource(
        id: st.url,
        title: S.isAr ? st.nameAr : st.nameEn,
        album: S.t('f_radio'),
        source: st.url,
      );
      Analytics.action('radio', 'play_${st.id}');
    } catch (_) {
      // أغلب الأسباب: مفيش نت، أو رابط البث وقف (بيتغيّر من لوحة التحكم)
      if (mounted) setState(() => _failed = true);
      Analytics.action('radio', 'fail_${st.id}');
    }
  }

  Future<void> _stop() async {
    await KashefAudio.instance?.stop();
    if (mounted) setState(() => _currentId = null);
  }

  @override
  Widget build(BuildContext context) {
    final stations = AppScope.of(context).remote.stations;
    final audio = KashefAudio.instance;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_radio'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_failed)
          OfflineMessage(
            messageKey: 'offline_radio',
            onRetry: () {
              final st = stations.where((s) => s.id == _currentId).firstOrNull ?? stations.first;
              _play(st);
            },
          ),
        for (final st in stations)
          Card(
            child: StreamBuilder<PlayerState>(
              stream: audio?.state,
              builder: (context, snap) {
                final active = _currentId == st.id;
                final ps = snap.data;
                final loading = active &&
                    (ps?.processingState == ProcessingState.loading || ps?.processingState == ProcessingState.buffering);
                final playing = active && (ps?.playing ?? false) && !loading;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.green,
                    child: Icon(Icons.radio_rounded, color: AppColors.goldLight),
                  ),
                  title: Text(S.isAr ? st.nameAr : st.nameEn, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: loading ? Text(S.t('radio_loading')) : null,
                  trailing: loading
                      ? const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : IconButton.filled(
                          tooltip: playing ? S.t('radio_stop') : S.t('radio_play'),
                          style: IconButton.styleFrom(backgroundColor: AppColors.gold),
                          icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded, color: Colors.white),
                          onPressed: () => playing ? _stop() : _play(st),
                        ),
                );
              },
            ),
          ),
      ]),
    );
  }
}
