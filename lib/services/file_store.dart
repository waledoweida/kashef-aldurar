import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// الملفات الكبيرة (أصوات، بيانات) مش جوه التطبيق عشان حجمه يفضل صغير على جوجل بلاي.
/// بتتحمّل أول مرة بس من GitHub Pages وتتحفظ على الموبايل، وبعد كده تشتغل من غير نت.
class FileStore {
  /// GitHub Pages بتاع المستودع (فولدر docs/files على فرع main)
  static const baseUrl = 'https://waledoweida.github.io/kashef-aldurar/files/';

  static Uri urlFor(String path) {
    if (path.startsWith('https://')) return Uri.parse(path);
    final clean = path.replaceAll(RegExp(r'^/+'), '');
    if (clean.contains('..')) throw ArgumentError('bad path');
    return Uri.parse('$baseUrl$clean');
  }

  /// فولدر الملفات المحمّلة كلها. التلاوات في فولدر جوه منه (recitations/).
  static Future<Directory> root() async {
    final dir = Directory('${(await getApplicationSupportDirectory()).path}/files');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static String localName(String path) => path.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

  static Future<File?> cached(String path) async {
    final f = File('${(await root()).path}/${localName(path)}');
    return await f.exists() && await f.length() > 0 ? f : null;
  }

  /// يرجّع الملف المحفوظ، أو يحمّله. onProgress من 0 لـ 1 (أو null لو الحجم مش معروف).
  /// بيرمي FileStoreOffline لو مفيش نت، عشان الشاشة تعرض رسالة واضحة.
  static Future<File> ensure(String path, {void Function(double? p)? onProgress}) async {
    final existing = await cached(path);
    if (existing != null) return existing;
    final target = File('${(await root()).path}/${localName(path)}');
    return download(urlFor(path), target, onProgress: onProgress);
  }

  /// تحميل رابط لملف معيّن. بيتستخدم من ensure ومن تحميل التلاوات (ملف لكل آية).
  /// minBytes: أي ملف أصغر من كده يتحسب ناقص (زي صفحة خطأ رجعت بدل الصوت).
  static Future<File> download(Uri url, File target,
      {void Function(double? p)? onProgress, int minBytes = 1, http.Client? client}) async {
    await target.parent.create(recursive: true);
    // بنحمّل في ملف مؤقت ونغيّر اسمه في الآخر، عشان تحميل اتقطع في النص مايتحسبش ملف سليم
    final tmp = File('${target.path}.part');
    final c = client ?? http.Client();
    try {
      final res = await c.send(http.Request('GET', url)).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw FileStoreOffline();
      final total = res.contentLength;
      var got = 0;
      final sink = tmp.openWrite();
      try {
        await for (final chunk in res.stream.timeout(const Duration(seconds: 30))) {
          sink.add(chunk);
          got += chunk.length;
          onProgress?.call(total != null && total > 0 ? got / total : null);
        }
      } finally {
        await sink.close();
      }
      if (got < minBytes) throw FileStoreOffline();
      return await tmp.rename(target.path);
    } on SocketException {
      throw FileStoreOffline();
    } on TimeoutException {
      throw FileStoreOffline();
    } on http.ClientException {
      throw FileStoreOffline();
    } finally {
      if (client == null) c.close();
      if (await tmp.exists()) {
        try {
          await tmp.delete();
        } catch (_) {}
      }
    }
  }
}

class FileStoreOffline implements Exception {}
