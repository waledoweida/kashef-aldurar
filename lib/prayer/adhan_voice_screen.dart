import 'dart:async';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../theme.dart';
import 'adhan_voice.dart';
import 'prayer_settings.dart';

/// اسم الصوت اللي بيظهر في الإعدادات
String adhanVoiceTitle(String key, {String? customName}) => switch (key) {
      systemAdhanVoice => S.t('voice_system'),
      customAdhanVoice => customName ?? S.t('voice_custom'),
      _ => S.t('voice_$key'),
    };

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

  Future<void> _preview(String key, String raw) async {
    _done?.cancel();
    if (_playing == key) {
      setState(() => _playing = null);
      await KashefNative.stopAdhanPreview();
      return;
    }
    setState(() => _playing = key);
    Analytics.action('prayer', 'voice_preview_$key');
    final ms = await KashefNative.previewAdhan(raw);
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

  void _toast(String key) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(S.t(key))));
  }

  /// المستخدم يختار ملف صوت من موبايله. التطبيق بينسخه عنده في ملفاته الخاصة، فبيفضل على الجهاز ده بس.
  Future<void> _pick(PrayerSettings s) async {
    if (_playing == customAdhanVoice) await _preview(customAdhanVoice, customAdhanVoice);
    final r = await KashefNative.pickAdhanFile();
    if (!mounted || r == null) return;
    final err = r['error'];
    if (err is String) {
      _toast(const {'too_big', 'not_audio', 'no_picker'}.contains(err) ? 'voice_err_$err' : 'voice_err_not_audio');
      return;
    }
    final name = (r['name'] as String?)?.trim();
    await s.setCustomVoice(name == null || name.isEmpty ? S.t('voice_custom') : name);
    Analytics.action('prayer', 'voice_custom_set');
    if (mounted) _toast('voice_custom_saved');
  }

  Future<void> _remove(PrayerSettings s) async {
    if (_playing == customAdhanVoice) await _preview(customAdhanVoice, customAdhanVoice);
    await KashefNative.deleteCustomAdhan();
    await s.removeCustomVoice();
    Analytics.action('prayer', 'voice_custom_remove');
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
          Widget option(String key, {AdhanVoice? voice, String? raw, List<Widget> extra = const []}) {
            final on = selected == key;
            final sound = raw ?? voice?.raw;
            final playing = sound != null && _playing == key;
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
              title: Text(adhanVoiceTitle(key, customName: s.customVoiceName),
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(S.t(key == systemAdhanVoice ? 'voice_system_sub' : 'voice_${key}_sub')),
              trailing: sound == null
                  ? null
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      ...extra,
                      IconButton.filledTonal(
                        key: ValueKey('voice_play_$key'),
                        tooltip: S.t(playing ? 'voice_stop' : 'voice_listen'),
                        onPressed: () => _preview(key, sound),
                        icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
                      ),
                    ]),
            );
          }

          return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 24), children: [
            Card(
              child: Column(children: [
                for (final v in voices) option(v.key, voice: v),
                option(systemAdhanVoice),
              ]),
            ),
            const SizedBox(height: 12),
            Card(
              key: const ValueKey('voice_custom_card'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ListTile(
                  title: Text(S.t('voice_custom_section'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(S.t('voice_custom_section_sub')),
                ),
                if (s.customVoiceName != null)
                  option(customAdhanVoice, raw: customAdhanVoice, extra: [
                    IconButton(
                      key: const ValueKey('voice_custom_remove'),
                      tooltip: S.t('voice_custom_remove'),
                      onPressed: () => _remove(s),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: OutlinedButton.icon(
                    key: const ValueKey('voice_pick'),
                    onPressed: () => _pick(s),
                    icon: const Icon(Icons.library_music_rounded),
                    label: Text(S.t(s.customVoiceName == null ? 'voice_pick' : 'voice_pick_again')),
                  ),
                ),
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
