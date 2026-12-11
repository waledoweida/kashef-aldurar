import 'package:flutter/foundation.dart';

import 'adhan_voices.g.dart';

/// صوت أذان متسجّل في res/raw باسم `adhan_<key>`. الملفات بتتنزّل وقت البناء
/// (tool/fetch_sounds.py) بعد التأكد من ترخيصها، و[credit] هو سطر النسبة المطلوب بالترخيص.
class AdhanVoice {
  final String key;
  final String credit;
  final int seconds;
  const AdhanVoice(this.key, this.credit, this.seconds);

  /// اسم المورد في res/raw، وهو اللي كود أندرويد بيشغّله
  String get raw => 'adhan_$key';
}

/// «صوت الإشعارات العادي» في الموبايل: موجود دايمًا، حتى لو مفيش ولا تسجيل نزل
const systemAdhanVoice = 'system';

/// قايمة الأصوات الموجودة في النسخة دي. متغيرة عشان الاختبارات بس.
@visibleForTesting
List<AdhanVoice> adhanVoicesOverride = const [];

List<AdhanVoice> get adhanVoices => adhanVoicesOverride.isNotEmpty ? adhanVoicesOverride : kAdhanVoices;

AdhanVoice? adhanVoiceByKey(String key) {
  for (final v in adhanVoices) {
    if (v.key == key) return v;
  }
  return null;
}
