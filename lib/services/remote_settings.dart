import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// إذاعة من اللي لوحة التحكم بتحددهم
class RadioStation {
  final String id;
  final String nameAr;
  final String nameEn;
  final String url;
  const RadioStation(this.id, this.nameAr, this.nameEn, this.url);

  Map<String, dynamic> toJson() => {'id': id, 'ar': nameAr, 'en': nameEn, 'url': url};

  static RadioStation? fromJson(Object? j) {
    if (j is! Map) return null;
    final url = '${j['url'] ?? ''}';
    if (!url.startsWith('https://')) return null; // أندرويد بيمنع http العادي، ورابط غلط يبقى أحسن مايظهرش
    return RadioStation('${j['id'] ?? url}', '${j['ar'] ?? ''}', '${j['en'] ?? j['ar'] ?? ''}', url);
  }
}

/// إذاعة القرآن الكريم من القاهرة: موجودة جوه التطبيق عشان الميزة تشتغل
/// من أول فتحة حتى لو لوحة التحكم لسه ما اتربطتش.
const defaultStations = [
  RadioStation('cairo', 'إذاعة القرآن الكريم من القاهرة', 'Quran Radio Cairo', 'https://stream.radiojar.com/8s5u5tpdtwzuv'),
];

/// إعدادات بتتحكم فيها لوحة التحكم (settings/app في Firestore).
/// آخر نسخة بتتحفظ على الموبايل، فالتطبيق بيشتغل بيها من غير نت.
class RemoteSettings {
  final int latestBuild;
  final String updateMessageAr;
  final String updateMessageEn;
  final List<RadioStation> stations;

  /// سعر جرام الدهب عيار 24 وجرام الفضة الاسترشادي من لوحة التحكم (0 = مش متحدد).
  /// الحاسبة بتعرضه كاقتراح بس، والمستخدم بيكتب السعر اللي يعرفه.
  final double goldPrice;
  final double silverPrice;

  /// رقم آخر تعديل لكل ملف محتوى من اللوحة (adhkar / hisn / nawawi ← وقت الحفظ).
  /// 0 أو مش موجود = التطبيق يستخدم الملف اللي جواه. التطبيق بيجيب الملف بس لما الرقم يتغير.
  final Map<String, int> contentVersions;

  const RemoteSettings({
    this.latestBuild = 0,
    this.updateMessageAr = '',
    this.updateMessageEn = '',
    this.stations = defaultStations,
    this.goldPrice = 0,
    this.silverPrice = 0,
    this.contentVersions = const {},
  });

  // مقصود إن مفيش أي حقل «تحديث إجباري» هنا: التحديث اختياري دايمًا (قرار ثابت للتطبيق)

  static RemoteSettings fromMap(Map<String, dynamic> m) {
    final list = (m['stations'] is List ? m['stations'] as List : const [])
        .map(RadioStation.fromJson)
        .whereType<RadioStation>()
        .toList();
    return RemoteSettings(
      latestBuild: (m['latestBuild'] as num?)?.toInt() ?? 0,
      updateMessageAr: '${m['updateMessageAr'] ?? ''}',
      updateMessageEn: '${m['updateMessageEn'] ?? ''}',
      stations: list.isEmpty ? defaultStations : list,
      goldPrice: _price(m['goldPrice']),
      silverPrice: _price(m['silverPrice']),
      contentVersions: {
        if (m['contentVersions'] is Map)
          for (final e in (m['contentVersions'] as Map).entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
      },
    );
  }

  static double _price(Object? v) {
    final d = v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
    return d.isFinite && d > 0 ? d : 0;
  }

  Map<String, dynamic> toMap() => {
        'latestBuild': latestBuild,
        'updateMessageAr': updateMessageAr,
        'updateMessageEn': updateMessageEn,
        'stations': stations.map((s) => s.toJson()).toList(),
        'goldPrice': goldPrice,
        'silverPrice': silverPrice,
        'contentVersions': contentVersions,
      };

  static RemoteSettings cached(SharedPreferences p) {
    try {
      final raw = p.getString('remote_settings');
      if (raw == null) return const RemoteSettings();
      return fromMap((jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      return const RemoteSettings();
    }
  }

  /// بيجيب أحدث إعدادات ويحفظها؛ لو مفيش نت يرجّع المحفوظ
  static Future<RemoteSettings> refresh(SharedPreferences p, {required bool firebaseReady}) async {
    if (!firebaseReady) return cached(p);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('settings')
          .doc('app')
          .get()
          .timeout(const Duration(seconds: 10));
      final data = doc.data();
      if (data == null) return cached(p);
      final s = fromMap(data);
      await p.setString('remote_settings', jsonEncode(s.toMap()));
      return s;
    } catch (_) {
      return cached(p);
    }
  }
}
