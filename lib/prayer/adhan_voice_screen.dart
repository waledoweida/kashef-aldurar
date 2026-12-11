import 'dart:async';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../theme.dart';
import 'adhan_voice.dart';

/// اسم الصوت اللي بيظهر في الإعدادات
String adhanVoiceTitle(String key) => S.t(key == systemAdhanVoice ? 'voice_system' : 'voice_$key');

/// اختيار صوت الأذان: جنب كل صوت زرار يسمّعه قبل الاختيار، وتحت مصادر التسجيلات وتراخيصها
/// (شرط النسبة في تراخيص CC BY / CC BY-SA إن اسم صاحب التسجيل والترخيص يظهروا للمستخدم).
class AdhanVoiceScreen extends StatefulWidget {
  const AdhanVoiceScreen({super.key});

  @override
  State<AdhanVoiceScreen> createState() => _AdhanVoiceScreenState();
}

class _AdhanVoiceScreenState extends State<AdhanVoiceScreen> {
  String? _playing;
  Timer? _done;

  @override
  void dispose() {
    _done?.cancel();
    if (_playing != null) KashefNative.stopAdhanPreview();
    super.dispose();
  }

  Future<void> _preview(AdhanVoice v) async {
    _done?.cancel();
    if (_playing == v.key) {
      setState(() => _playing = null);
      await KashefNative.stopAdhanPreview();
      return;
    }
    setState(() => _playing = v.key);
    Analytics.action('prayer', 'voice_preview_${v.key}');
    final ms = await KashefNative.previewAdhan(v.raw);
    if (!mounted) return;
    if (ms == null) {
      setState(() => _playing = null);
      return;
    }
    // الزرار يرجع «اسمع» لوحده لما التسجيل يخلص
    _done = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _playing = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).prayer;
    final voices = adhanVoices;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('adhan_voice'))),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final selected = s.adhanVoice;
          Widget option(String key, {AdhanVoice? voice}) {
            final on = selected == key;
            final playing = voice != null && _playing == voice.key;
            return ListTile(
              key: ValueKey('voice_$key'),
              contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 8),
              onTap: () {
                s.setAdhanVoice(key);
                Analytics.action('prayer', 'voice_$key');
              },
              leading: Icon(
                on ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                color: on ? AppColors.gold : AppColors.textMuted,
              ),
              title: Text(adhanVoiceTitle(key), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(S.t(key == systemAdhanVoice ? 'voice_system_sub' : 'voice_${key}_sub')),
              trailing: voice == null
                  ? null
                  : IconButton.filledTonal(
                      key: ValueKey('voice_play_$key'),
                      tooltip: S.t(playing ? 'voice_stop' : 'voice_listen'),
                      onPressed: () => _preview(voice),
                      icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
                    ),
            );
          }

          return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 24), children: [
            Card(
              child: Column(children: [
                for (final v in voices) option(v.key, voice: v),
                option(systemAdhanVoice),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
              child: Text(
                S.t(voices.isEmpty ? 'voice_none' : 'voice_note'),
                key: const ValueKey('voice_hint'),
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.5),
              ),
            ),
            if (voices.isNotEmpty) ...[
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(S.t('voice_credits'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                child:
                    Text(S.t('voice_credits_sub'), style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ),
              for (final v in voices)
                Padding(
                  key: ValueKey('voice_credit_${v.key}'),
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(adhanVoiceTitle(v.key), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    // اسم الملف وصاحبه والترخيص بالإنجليزي زي ما هم في Commons، فبيتكتبوا من الشمال لليمين
                    Text(v.credit,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ]),
                ),
            ],
          ]);
        },
      ),
    );
  }
}
