import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class Hadith {
  const Hadith({required this.number, required this.text, this.grades = const []});

  final int number;
  final String text;
  final List<String> grades;
}

class HadithBook {
  const HadithBook({
    required this.id,
    required this.title,
    required this.count,
    required this.source,
    this.assetPath,
    this.url,
    this.approxMb = 0,
  });

  final String id;
  final String title;
  final int count;
  final String source;
  final String? assetPath;
  final String? url;
  final int approxMb;

  bool get bundled => assetPath != null;
}

/// الكتب المتاحة. النصوص من sunnah.com عبر مجموعة hadith-api المفتوحة
/// (Public Domain)، والأرقام هي أرقام sunnah.com نفسها.
/// رياض الصالحين مش موجود هنا: النسخة المتاحة ما اتأكدتش ضد sunnah.com.
const List<HadithBook> kHadithBooks = [
  HadithBook(
    id: 'nawawi40',
    title: 'الأربعون النووية',
    count: 42,
    source: 'sunnah.com',
    assetPath: 'assets/hadith/nawawi40.json',
  ),
  HadithBook(
    id: 'qudsi40',
    title: 'الأحاديث القدسية',
    count: 40,
    source: 'sunnah.com',
    assetPath: 'assets/hadith/qudsi40.json',
  ),
  HadithBook(
    id: 'bukhari',
    title: 'صحيح البخاري',
    count: 7589,
    source: 'sunnah.com',
    url: 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-bukhari.min.json',
    approxMb: 10,
  ),
  HadithBook(
    id: 'muslim',
    title: 'صحيح مسلم',
    count: 7563,
    source: 'sunnah.com',
    url: 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-muslim.min.json',
    approxMb: 10,
  ),
];

class HadithRepository {
  HadithRepository._();
  static final HadithRepository instance = HadithRepository._();

  final Map<String, List<Hadith>> _cache = {};

  Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/hadith');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _file(HadithBook book) async {
    final dir = await _dir();
    return File('${dir.path}/${book.id}.json');
  }

  Future<bool> isDownloaded(HadithBook book) async {
    if (book.bundled) return true;
    final file = await _file(book);
    return file.exists();
  }

  Future<double> downloadProgress(HadithBook book) async {
    if (book.bundled) return 1;
    final file = await _file(book);
    if (!await file.exists()) return 0;
    final size = await file.length();
    final total = book.approxMb * 1024 * 1024;
    if (total == 0) return 0;
    return (size / total).clamp(0.0, 1.0);
  }

  Future<List<Hadith>> load(
    HadithBook book, {
    void Function(double progress)? onProgress,
  }) async {
    final cached = _cache[book.id];
    if (cached != null) return cached;

    String raw;
    if (book.bundled) {
      raw = await rootBundle.loadString(book.assetPath!);
    } else {
      raw = await _download(book, onProgress: onProgress);
    }
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final list = (data['hadiths'] as List).cast<Map<String, dynamic>>().map((h) {
      final grades = (h['grades'] as List?)
              ?.cast<Map<String, dynamic>>()
              .map((g) => '${g['name'] ?? ''}: ${g['grade'] ?? ''}')
              .toList() ??
          const <String>[];
      return Hadith(
        number: (h['hadithnumber'] ?? h['n'] as num).toInt(),
        text: (h['text'] as String? ?? '').trim(),
        grades: grades,
      );
    }).toList(growable: false);
    _cache[book.id] = list;
    return list;
  }

  /// تحميل مرة واحدة مع دعم الاستكمال لو النت قطع.
  Future<String> _download(
    HadithBook book, {
    void Function(double progress)? onProgress,
  }) async {
    final file = await _file(book);
    var existing = await file.exists() ? await file.length() : 0;

    if (existing > 0) {
      try {
        final parsed = jsonDecode(await file.readAsString());
        if (parsed is Map<String, dynamic> && parsed['hadiths'] is List) {
          return await file.readAsString();
        }
      } catch (_) {
        // ملف ناقص: نكمل من آخره.
      }
    }

    final request = http.Request('GET', Uri.parse(book.url!));
    if (existing > 0) {
      request.headers['Range'] = 'bytes=$existing-';
    }
    final response = await request.send();
    if (existing > 0 && response.statusCode != 206) {
      existing = 0;
      await file.writeAsString('');
    }
    if (response.statusCode >= 400) {
      throw Exception('تعذّر تحميل ${book.title} (${response.statusCode})');
    }
    final total = (response.contentLength ?? 0) + existing;
    var received = existing;
    final sink = file.openWrite(mode: FileMode.append);
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress?.call(received / total);
      }
    } finally {
      await sink.flush();
      await sink.close();
    }
    return file.readAsString();
  }

  Future<void> delete(HadithBook book) async {
    _cache.remove(book.id);
    final file = await _file(book);
    if (await file.exists()) await file.delete();
  }

  List<Hadith> search(List<Hadith> source, String query, {int limit = 200}) {
    final q = _normalize(query).trim();
    if (q.length < 2) return const [];
    final hits = <Hadith>[];
    for (final hadith in source) {
      if (_normalize(hadith.text).contains(q)) {
        hits.add(hadith);
        if (hits.length >= limit) break;
      }
    }
    return hits;
  }

  static const _diacritics = <int>[
    0x064B, 0x064C, 0x064D, 0x064E, 0x064F, 0x0650, 0x0651, 0x0652, //
    0x0653, 0x0654, 0x0655, 0x0656, 0x0657, 0x0658, 0x0670, 0x06D6,
    0x06D7, 0x06D8, 0x06D9, 0x06DA, 0x06DB, 0x06DC, 0x06DF, 0x06E0,
    0x06E1, 0x06E2, 0x06E3, 0x06E4, 0x06E7, 0x06E8, 0x06EA, 0x06EB,
    0x06EC, 0x06ED, 0x0640, 0x06DD, 0x06DE,
  ];

  static String _normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (_diacritics.contains(rune)) continue;
      switch (rune) {
        case 0x0622:
        case 0x0623:
        case 0x0625:
        case 0x0671:
          buffer.writeCharCode(0x0627);
          break;
        case 0x0649:
          buffer.writeCharCode(0x064A);
          break;
        case 0x0629:
          buffer.writeCharCode(0x0647);
          break;
        default:
          buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }
}
