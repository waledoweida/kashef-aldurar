import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// أسعار الدهب والفضة من غير مفتاح ولا حساب: مشروع أسعار العملات المفتوح
/// (fawazahmed0/exchange-api) بيدّي سعر أونصة الدهب (xau) والفضة (xag) بكل العملات.
/// السعر ده سعر السوق العالمي محوّل بسعر الصرف، فممكن يختلف شوية عن محل الصاغة،
/// وعشان كده الحاسبة بتسيب المستخدم يعدّله.
const troyOunceGrams = 31.1034768;

class MetalPrices {
  /// سعر جرام الدهب عيار 24 وجرام الفضة بالعملة المختارة
  final double gold24;
  final double silver;
  final String currency;

  /// تاريخ الأسعار زي ما المصدر كاتبه (yyyy-mm-dd)
  final String date;

  const MetalPrices({required this.gold24, required this.silver, required this.currency, this.date = ''});
}

/// العملات اللي الحاسبة بتعرضها. الكود بالحروف الصغيرة زي ما المصدر بيستخدمه.
const zakatCurrencies = {
  'egp': ('جنيه مصري', 'Egyptian pound'),
  'sar': ('ريال سعودي', 'Saudi riyal'),
  'aed': ('درهم إماراتي', 'UAE dirham'),
  'kwd': ('دينار كويتي', 'Kuwaiti dinar'),
  'qar': ('ريال قطري', 'Qatari riyal'),
  'bhd': ('دينار بحريني', 'Bahraini dinar'),
  'omr': ('ريال عماني', 'Omani rial'),
  'jod': ('دينار أردني', 'Jordanian dinar'),
  'iqd': ('دينار عراقي', 'Iraqi dinar'),
  'lyd': ('دينار ليبي', 'Libyan dinar'),
  'tnd': ('دينار تونسي', 'Tunisian dinar'),
  'dzd': ('دينار جزائري', 'Algerian dinar'),
  'mad': ('درهم مغربي', 'Moroccan dirham'),
  'usd': ('دولار أمريكي', 'US dollar'),
  'eur': ('يورو', 'Euro'),
  'gbp': ('جنيه إسترليني', 'British pound'),
  'try': ('ليرة تركية', 'Turkish lira'),
};

/// العملة الافتراضية من بلد الموبايل، ولو مش معروفة الجنيه المصري
String currencyForCountry(String? country) {
  const map = {
    'EG': 'egp', 'SA': 'sar', 'AE': 'aed', 'KW': 'kwd', 'QA': 'qar', 'BH': 'bhd', 'OM': 'omr', //
    'JO': 'jod', 'IQ': 'iqd', 'LY': 'lyd', 'TN': 'tnd', 'DZ': 'dzd', 'MA': 'mad', 'US': 'usd', //
    'GB': 'gbp', 'TR': 'try', 'DE': 'eur', 'FR': 'eur', 'IT': 'eur', 'ES': 'eur', 'NL': 'eur', //
    'BE': 'eur', 'AT': 'eur', 'IE': 'eur',
  };
  return map[country?.toUpperCase()] ?? 'egp';
}

class MetalPriceService {
  static const _hosts = [
    'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/',
    'https://latest.currency-api.pages.dev/v1/currencies/',
  ];

  /// الاختبارات بتبدّله عشان مايحصلش اتصال بالنت
  static Future<MetalPrices?> Function(String currency) fetcher = fetch;

  /// سعر الأونصة بالعملة من ملف xau.json أو xag.json، أو null لو الملف مش مفهوم
  static ({double ounce, String date})? parseOunce(String body, String metal, String currency) {
    try {
      final j = jsonDecode(body);
      if (j is! Map) return null;
      final rates = j[metal];
      if (rates is! Map) return null;
      final v = rates[currency];
      final d = v is num ? v.toDouble() : double.nan;
      if (!d.isFinite || d <= 0) return null;
      return (ounce: d, date: '${j['date'] ?? ''}');
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _get(http.Client c, String file) async {
    for (final h in _hosts) {
      try {
        final r = await c.get(Uri.parse('$h$file')).timeout(const Duration(seconds: 8));
        if (r.statusCode == 200) return utf8.decode(r.bodyBytes);
      } catch (_) {
        // نجرّب المصدر الاحتياطي
      }
    }
    return null;
  }

  /// يجيب سعر جرام الدهب عيار 24 والفضة. null لو مفيش نت أو العملة مش موجودة.
  static Future<MetalPrices?> fetch(String currency, {http.Client? client}) async {
    final c = client ?? http.Client();
    try {
      final bodies = await Future.wait([_get(c, 'xau.min.json'), _get(c, 'xag.min.json')]);
      if (bodies[0] == null || bodies[1] == null) return null;
      final gold = parseOunce(bodies[0]!, 'xau', currency);
      final silver = parseOunce(bodies[1]!, 'xag', currency);
      if (gold == null || silver == null) return null;
      return MetalPrices(
        gold24: gold.ounce / troyOunceGrams,
        silver: silver.ounce / troyOunceGrams,
        currency: currency,
        date: gold.date,
      );
    } finally {
      if (client == null) c.close();
    }
  }
}
