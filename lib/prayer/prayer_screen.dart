import 'dart:async';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../salawat/salawat_reminder_tile.dart';
import 'sound_preview.dart';
import '../services/analytics.dart';
import '../services/native.dart';
import '../theme.dart';
import 'adhan_voice_screen.dart';
import 'cities.dart';
import 'location.dart';
import 'prayer_settings.dart';
import 'prayer_times.dart';

String formatTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? S.t('am') : S.t('pm')}';
}

String formatCountdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> with WidgetsBindingObserver {
  Timer? _tick;
  bool _locating = false;

  /// اللي ممكن يمنع الأذان أو يأخّره على الموبايل ده (الإذن، البطارية، الإشعارات)
  AdhanStatus? _status;

  Future<void> _checkStatus() async {
    final st = await KashefNative.adhanStatus();
    if (mounted) setState(() => _status = st);
  }

  /// المستخدم راجع من الإعدادات: نشوف اتغيّر إيه ونعيد جدولة المنبّه
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatus();
      AppScope.of(context).prayer.syncNative();
    }
  }

  Future<void> _testAdhan(PrayerSettings s) async {
    Analytics.action('prayer', 'adhan_test');
    await KashefNative.testAdhan(title: S.t('adhan_test'), body: s.placeName);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(S.t('adhan_test_set'))));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
    // العدّ التنازلي محتاج يتحدّث كل ثانية؛ التايمر بيقف أول ما الشاشة تتقفل
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _locate(PrayerSettings s) async {
    setState(() => _locating = true);
    final err = await detectLocation(s);
    if (!mounted) return;
    setState(() => _locating = false);
    Analytics.action('prayer', err == null ? 'gps_ok' : 'gps_fail');
    if (err != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
  }

  Future<void> _pickCity(PrayerSettings s) async {
    final c = await showModalBottomSheet<City>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(children: [
        for (final c in cities)
          ListTile(title: Text(c.name), subtitle: Text(c.country), onTap: () => Navigator.pop(ctx, c)),
      ]),
    );
    if (c != null) {
      await s.setCity(c);
      Analytics.action('prayer', 'city');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).prayer;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_prayer'))),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final now = DateTime.now();
          final today = s.timesFor(now);
          final next = s.next(now);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
            // كارت الصلاة الجاية والعدّ التنازلي
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(cardRadius),
                gradient: const LinearGradient(colors: [AppColors.greenDark, AppColors.green]),
                border: Border.all(color: AppColors.gold, width: 1.5),
              ),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.place_rounded, color: AppColors.goldLight, size: 18),
                  const SizedBox(width: 4),
                  Flexible(
                      child: Text(s.placeName,
                          style: const TextStyle(color: Colors.white70), overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: 10),
                Text('${S.t('next_prayer')}: ${S.t('p_${next.prayer.name}')}',
                    style: const TextStyle(color: AppColors.goldLight, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(formatCountdown(next.time.difference(now)),
                    key: const ValueKey('countdown'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()])),
              ]),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(children: [
                for (final p in Prayer.values)
                  ListTile(
                    leading: Icon(
                      p == next.prayer ? Icons.notifications_active_rounded : Icons.access_time_rounded,
                      color: p == next.prayer ? AppColors.gold : AppColors.textMuted,
                    ),
                    title: Text(S.t('p_${p.name}'),
                        style: TextStyle(fontWeight: p == next.prayer ? FontWeight.w800 : FontWeight.w500)),
                    trailing:
                        Text(formatTime(today[p]), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _locating ? null : () => _locate(s),
                  icon: _locating
                      ? const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.my_location_rounded),
                  label: Text(S.t('loc_detect')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickCity(s),
                  icon: const Icon(Icons.location_city_rounded),
                  label: Text(S.t('loc_pick')),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Card(
              child: Column(children: [
                SwitchListTile(
                  title: Text(S.t('adhan_alerts')),
                  subtitle: Text(S.t('adhan_alerts_sub')),
                  value: s.adhanAlerts,
                  onChanged: (v) {
                    s.setAdhanAlerts(v);
                    Analytics.action('prayer', v ? 'alerts_on' : 'alerts_off');
                  },
                ),
                ListTile(
                  key: const ValueKey('adhan_voice_tile'),
                  title: Text(S.t('adhan_voice')),
                  subtitle: Text(adhanVoiceTitle(s.adhanVoice, customName: s.customVoiceName)),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () {
                    Analytics.action('prayer', 'voice_open');
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhanVoiceScreen()));
                  },
                ),
                if (s.adhanAlerts) ..._adhanExtras(s),
                SwitchListTile(
                  title: Text(S.t('pinned_bar')),
                  subtitle: Text(S.t('pinned_bar_sub')),
                  value: s.pinnedBar,
                  onChanged: (v) {
                    s.setPinnedBar(v);
                    Analytics.action('prayer', v ? 'pinned_on' : 'pinned_off');
                  },
                ),
                ListTile(
                  title: Text(S.t('calc_method')),
                  subtitle: Text(S.t(methodById(s.methodId).nameKey)),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () async {
                    final id = await showModalBottomSheet<String>(
                      context: context,
                      showDragHandle: true,
                      builder: (ctx) => ListView(shrinkWrap: true, children: [
                        for (final m in calcMethods)
                          ListTile(
                            title: Text(S.t(m.nameKey)),
                            trailing:
                                m.id == s.methodId ? const Icon(Icons.check_rounded, color: AppColors.gold) : null,
                            onTap: () => Navigator.pop(ctx, m.id),
                          ),
                      ]),
                    );
                    if (id != null) await s.setMethod(id);
                  },
                ),
                SwitchListTile(
                  title: Text(S.t('hanafi_asr')),
                  value: s.hanafiAsr,
                  onChanged: s.setHanafi,
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Card(
              key: const ValueKey('pr_remind_card'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ListTile(
                  title: Text(S.t('pr_remind_section'), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                ..._reminder(
                  key: 'pr_before',
                  icon: Icons.alarm_rounded,
                  on: s.remindBefore,
                  minutes: s.remindBeforeMin,
                  choices: PrayerSettings.beforeChoices,
                  set: s.setRemindBefore,
                ),
                if (s.remindBefore)
                  SwitchListTile(
                    key: const ValueKey('pr_before_voice'),
                    contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 12),
                    secondary: const SoundPreviewButton(raw: 'remind_dhuhr', small: true),
                    title: Text(S.t('pr_before_voice')),
                    subtitle: Text(S.t('pr_before_voice_sub')),
                    value: s.reminderVoice,
                    onChanged: (v) {
                      s.setReminderVoice(v);
                      Analytics.action('prayer', v ? 'pr_before_voice_on' : 'pr_before_voice_off');
                    },
                  ),
                ..._reminder(
                  key: 'pr_after',
                  icon: Icons.mosque_rounded,
                  on: s.remindAfter,
                  minutes: s.remindAfterMin,
                  choices: PrayerSettings.afterChoices,
                  set: s.setRemindAfter,
                ),
                SalawatReminderTile(prayer: s),
                const SizedBox(height: 8),
              ]),
            ),
          ]);
        },
      ),
    );
  }

  /// تذكير قبل الأذان أو بعده: مفتاح التشغيل، وتحته الدقايق لو شغّال
  List<Widget> _reminder({
    required String key,
    required IconData icon,
    required bool on,
    required int minutes,
    required List<int> choices,
    required Future<void> Function(bool on, {int? minutes}) set,
  }) =>
      [
        SwitchListTile(
          key: ValueKey(key),
          secondary: Icon(icon),
          title: Text(S.t(key)),
          subtitle: Text(S.t('${key}_sub').replaceAll('{m}', S.minutes(minutes))),
          value: on,
          onChanged: (v) {
            set(v);
            Analytics.action('prayer', v ? '${key}_on' : '${key}_off');
          },
        ),
        if (on)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 4, children: [
              for (final m in choices)
                ChoiceChip(
                  key: ValueKey('${key}_$m'),
                  label: Text(S.minutes(m)),
                  selected: minutes == m,
                  onSelected: (_) => set(true, minutes: m),
                ),
            ]),
          ),
      ];

  /// تحت تنبيه الأذان: الأذان في الصامت، وأي حاجة على الموبايل ممكن تمنعه أو تأخّره، وزرار التجربة
  List<Widget> _adhanExtras(PrayerSettings s) {
    final st = _status;
    Widget fix(String key, IconData icon, VoidCallback onTap) => ListTile(
          key: ValueKey(key),
          leading: Icon(icon, color: Theme.of(context).colorScheme.error),
          title: Text(S.t(key), style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(S.t('${key}_sub')),
          onTap: () {
            Analytics.action('prayer', key);
            onTap();
          },
        );
    return [
      SwitchListTile(
        key: const ValueKey('adhan_silent'),
        title: Text(S.t('adhan_silent')),
        subtitle: Text(S.t('adhan_silent_sub')),
        value: s.adhanInSilent,
        onChanged: s.setAdhanInSilent,
      ),
      if (st != null && !st.notifications)
        fix('adhan_fix_notif', Icons.notifications_off_rounded, KashefNative.openNotificationSettings),
      if (st != null && !st.exactAlarms)
        fix('adhan_fix_exact', Icons.alarm_off_rounded, KashefNative.openExactAlarmSettings),
      if (st != null && !st.battery)
        fix('adhan_fix_battery', Icons.battery_alert_rounded, KashefNative.openAppSettings),
      ListTile(
        key: const ValueKey('adhan_test'),
        leading: const Icon(Icons.play_circle_outline_rounded, color: AppColors.gold),
        title: Text(S.t('adhan_test')),
        subtitle: Text(S.t('adhan_test_sub')),
        onTap: () => _testAdhan(s),
      ),
    ];
  }
}
