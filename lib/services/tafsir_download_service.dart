import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// تفسير قابل للتحميل مرة واحدة وتخزينه على الجهاز.
class DownloadableTafsir {
  const DownloadableTafsir({
    required this.id,
    required this.title,
    required this.author,
    required this.slug,
    required this.approxMb,
  });

  final String id;
  final String title;
  final String author;

  /// اسم الملف في مصدر البيانات.
  final String slug;

  /// الحجم التقريبي بالميجابايت، معروض قبل التحميل.
  final int approxMb;
}

/// تحميل التفاسير الكبيرة مرة واحدة وتخزينها، بنفس أسلوب تحميل تلاوة الحفظ.
///
/// المصدر: المكتبة الوقفية العالمية للقرآن (QUL — qul.tarteel.ai) عبر مستودع
/// spa5k/tafsir_api، وكل سورة ملف مستقل فيه السورة ورقم الآية لكل مدخل،
/// فمفيش أي ربط تخميني بين النص والآية.
class TafsirDownloadService {
  TafsirDownloadService._();

  static final TafsirDownloadService instance = TafsirDownloadService._();

  static const String sourceName =
      'المكتبة الوقفية العالمية للقرآن (QUL — qul.tarteel.ai)';

  /// نفس الملفات على شبكة توصيل أسرع، والاحتياطي هو المستودع مباشرة.
  static const List<String> _bases = [
    'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir',
    'https://raw.githubusercontent.com/spa5k/tafsir_api/main/tafsir',
  ];

  static const List<DownloadableTafsir> available = [
    DownloadableTafsir(
      id: 'ibnkathir',
      title: 'تفسير القرآن العظيم',
      author: 'ابن كثير (ت 774هـ)',
      slug: 'ar-tafsir-ibn-kathir',
      approxMb: 86,
    ),
    DownloadableTafsir(
      id: 'tabari',
      title: 'جامع البيان',
      author: 'الطبري (ت 310هـ)',
      slug: 'ar-tafsir-al-tabari',
      approxMb: 59,
    ),
    DownloadableTafsir(
      id: 'qurtubi',
      title: 'الجامع لأحكام القرآن',
      author: 'القرطبي (ت 671هـ)',
      slug: 'ar-tafseer-al-qurtubi',
      approxMb: 74,
    ),
    DownloadableTafsir(
      id: 'baghawi',
      title: 'معالم التنزيل',
      author: 'البغوي (ت 510هـ)',
      slug: 'ar-tafsir-al-baghawi',
      approxMb: 37,
    ),
  ];

  final Map<String, Map<int, Map<int, String>>> _cache = {};

  DownloadableTafsir? byId(String id) {
    for (final item in available) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// نفس مجلد التخزين اللي شاشة «المساحة المستخدمة» بتحسبه، فالتحميلات
  /// بتظهر هناك وتتقدر تتمسح منه كمان.
  Future<Directory> _dir(String id) async {
    final root = await getApplicationSupportDirectory();
    return Directory('${root.path}/tafsir/$id');
  }

  Future<File> _file(String id, int surah) async {
    final dir = await _dir(id);
    return File('${dir.path}/$surah.json');
  }

  /// هل السورة محمّلة؟
  Future<bool> hasSurah(String id, int surah) async {
    final file = await _file(id, surah);
    return file.exists();
  }

  /// عدد السور المحمّلة من 114.
  Future<int> downloadedCount(String id) async {
    final dir = await _dir(id);
    if (!await dir.exists()) return 0;
    var count = 0;
    for (var surah = 1; surah <= 114; surah++) {
      if (await File('${dir.path}/$surah.json').exists()) count++;
    }
    return count;
  }

  /// تحميل تفسير كامل (114 سورة). بيتخطى اللي اتحمّل قبل كده.
  Future<void> download(
    String id, {
    void Function(int done, int total)? onProgress,
  }) async {
    final item = byId(id);
    if (item == null) return;
    final dir = await _dir(id);
    if (!await dir.exists()) await dir.create(recursive: true);
    var done = 0;
    for (var surah = 1; surah <= 114; surah++) {
      final file = File('${dir.path}/$surah.json');
      if (!await file.exists()) {
        String? body;
        Object? lastError;
        for (final base in _bases) {
          try {
            final response = await http
                .get(Uri.parse('$base/${item.slug}/$surah.json'))
                .timeout(const Duration(seconds: 30));
            if (response.statusCode == 200 && response.body.isNotEmpty) {
              body = response.body;
              break;
            }
            lastError = 'HTTP ${response.statusCode}';
          } catch (error) {
            lastError = error;
          }
        }
        if (body == null) {
          throw Exception('تعذّر تحميل سورة $surah: $lastError');
        }
        await file.writeAsString(body);
      }
      done++;
      onProgress?.call(done, 114);
    }
    _cache.remove(id);
  }

  Future<void> delete(String id) async {
    final dir = await _dir(id);
    if (await dir.exists()) await dir.delete(recursive: true);
    _cache.remove(id);
  }

  Future<Map<int, String>> _surahMap(String id, int surah) async {
    final cached = _cache[id]?[surah];
    if (cached != null) return cached;
    final file = await _file(id, surah);
    if (!await file.exists()) return const {};
    final decoded = jsonDecode(await file.readAsString());
    final map = <int, String>{};
    if (decoded is List) {
      for (final entry in decoded) {
        if (entry is Map) {
          final ayah = (entry['ayah'] as num?)?.toInt();
          final text = (entry['text'] ?? '').toString().trim();
          if (ayah != null && text.isNotEmpty) map[ayah] = text;
        }
      }
    }
    _cache.putIfAbsent(id, () => {})[surah] = map;
    return map;
  }

  /// نص التفسير للآية من التفسير المحمّل، أو null.
  Future<String?> forAyah(String id, int surah, int ayah) async {
    final map = await _surahMap(id, surah);
    return map[ayah];
  }
}
