import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../prayer/prayer_settings.dart';
import '../prayer/sound_preview.dart';
import '../services/analytics.dart';

/// إشعار الصلاة على النبي ﷺ: التشغيل، وكل قد إيه، ووقته لو مرة في اليوم.
/// نفس العناصر في شاشة المليونية وفي شاشة المواقيت عشان الإعداد يبقى واحد في المكانين.
class SalawatReminderTile extends StatelessWidget {
  /// الصوت اللي بيتسمع لكل اختيار (صوت الإشعارات العادي مالوش معاينة)
  static const _previewRaw = {'voice': 'salawat_short', 'tone': 'salawat_tone'};

  final PrayerSettings prayer;
  final EdgeInsetsGeometry? contentPadding;
  final String titleKey;

  const SalawatReminderTile({
    super.key,
    required this.prayer,
    this.contentPadding,
    this.titleKey = 'salawat_notif',
  });

  Future<void> _pickTime(BuildContext context) async {
    final at = prayer.salawatAt;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: at ~/ 60, minute: at % 60));
    if (t == null) return;
    await prayer.setSalawatAt(t.hour * 60 + t.minute);
    if (!prayer.salawatReminder) await prayer.setSalawatReminder(true);
  }

  @override
  Widget build(BuildContext context) {
    final at = prayer.salawatAt;
    final time = TimeOfDay(hour: at ~/ 60, minute: at % 60).format(context);
    final every = prayer.salawatEvery;
    final sub = !prayer.salawatReminder
        ? S.t('salawat_remind_sub')
        : every == 0
            ? '${S.t('salawat_remind_at')} $time'
            : '${S.t('sw_every_$every')} ${S.t('sw_every_window')}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SwitchListTile(
        key: const ValueKey('salawat_remind'),
        contentPadding: contentPadding,
        secondary: const Icon(Icons.notifications_active_rounded),
        title: Text(S.t(titleKey)),
        subtitle: Text(sub),
        value: prayer.salawatReminder,
        onChanged: (v) {
          prayer.setSalawatReminder(v);
          if (v) Analytics.action('salawat', 'reminder_on');
        },
      ),
      if (prayer.salawatReminder)
        Padding(
          padding: contentPadding ?? const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (final h in PrayerSettings.salawatEveryChoices)
              ChoiceChip(
                key: ValueKey('sw_every_$h'),
                label: Text(S.t('sw_every_$h')),
                selected: every == h,
                onSelected: (_) {
                  prayer.setSalawatEvery(h);
                  Analytics.action('salawat', 'every_$h');
                },
              ),
            if (every == 0)
              TextButton.icon(
                key: const ValueKey('salawat_remind_time'),
                onPressed: () => _pickTime(context),
                icon: const Icon(Icons.schedule_rounded),
                label: Text('${S.t('salawat_change_time')} ($time)'),
              ),
          ]),
        ),
      if (prayer.salawatReminder)
        Padding(
          padding: (contentPadding ?? const EdgeInsets.symmetric(horizontal: 16)).add(const EdgeInsets.only(top: 8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(S.t('sw_sound'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final k in PrayerSettings.salawatSounds)
                ChoiceChip(
                  key: ValueKey('sw_sound_$k'),
                  label: Text(S.t('sw_sound_$k')),
                  selected: prayer.salawatSound == k,
                  onSelected: (_) {
                    prayer.setSalawatSound(k);
                    Analytics.action('salawat', 'sound_$k');
                  },
                ),
              if (_previewRaw[prayer.salawatSound] case final raw?)
                SoundPreviewButton(key: ValueKey('sw_sound_play_$raw'), raw: raw, small: true),
            ]),
          ]),
        ),
    ]);
  }
}
