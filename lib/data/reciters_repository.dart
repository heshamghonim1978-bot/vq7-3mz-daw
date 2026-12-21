import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class Moshaf {
  const Moshaf({
    required this.id,
    required this.name,
    required this.server,
    required this.surahTotal,
    required this.surahList,
  });

  final int id;
  final String name;
  final String server;
  final int surahTotal;
  final List<int> surahList;

  String urlFor(int surah) {
    final padded = surah.toString().padLeft(3, '0');
    return '${server.endsWith('/') ? server : '$server/'}$padded.mp3';
  }

  bool hasSurah(int surah) => surahList.contains(surah);
}

class Reciter {
  const Reciter({required this.id, required this.name, required this.moshafs});

  final int id;
  final String name;
  final List<Moshaf> moshafs;

  Moshaf? moshafById(int id) {
    for (final m in moshafs) {
      if (m.id == id) return m;
    }
    return moshafs.isEmpty ? null : moshafs.first;
  }
}

/// قائمة القراء من mp3quran.net (واجهة عامة مجانية)، تُحمَّل مرة وتُخزَّن.
/// الروابط الفعلية بصيغة: server + رقم السورة بثلاث خانات + .mp3
class RecitersRepository {
  RecitersRepository._();
  static final RecitersRepository instance = RecitersRepository._();

  static const _api = 'https://mp3quran.net/api/v3/reciters?language=ar';
  static const source = 'mp3quran.net';

  List<Reciter>? _cache;

  List<Reciter> get cached => _cache ?? const [];

  Future<List<Reciter>> load({bool force = false}) async {
    if (_cache != null && !force) return _cache!;
    final file = await _cacheFile();
    if (!force && await file.exists()) {
      final age = DateTime.now().difference((await file.stat()).modified);
      if (age.inDays < 7) {
        try {
          _cache = _parse(await file.readAsString());
          return _cache!;
        } catch (_) {
          // ملف تالف: نعيد التحميل.
        }
      }
    }
    final response = await http.get(Uri.parse(_api)).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception('تعذّر تحميل قائمة القراء (${response.statusCode})');
    }
    final body = utf8.decode(response.bodyBytes);
    _cache = _parse(body);
    await file.writeAsString(body);
    return _cache!;
  }

  List<Reciter> _parse(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final list = (data['reciters'] as List).cast<Map<String, dynamic>>();
    return list.map((r) {
      final moshafs = (r['moshaf'] as List).cast<Map<String, dynamic>>().map((m) {
        final surahList = (m['surah_list'] as String? ?? '')
            .split(',')
            .where((e) => e.trim().isNotEmpty)
            .map(int.parse)
            .toList(growable: false);
        return Moshaf(
          id: (m['id'] as num).toInt(),
          name: (m['name'] as String? ?? '').trim(),
          server: (m['server'] as String).trim(),
          surahTotal: (m['surah_total'] as num?)?.toInt() ?? surahList.length,
          surahList: surahList,
        );
      }).toList(growable: false);
      return Reciter(
        id: (r['id'] as num).toInt(),
        name: (r['name'] as String).trim(),
        moshafs: moshafs,
      );
    }).toList(growable: false);
  }

  Future<File> _cacheFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/reciters.json');
  }

  /// مسار ملف السورة المحمّل للاستماع بدون نت (أو null لو غير محمّل).
  Future<File?> downloadedSurah(int reciterId, int moshafId, int surah) async {
    final dir = await _downloadDir();
    final file = File('${dir.path}/${reciterId}_${moshafId}_$surah.mp3');
    return await file.exists() ? file : null;
  }

  Future<File> downloadSurah({
    required Reciter reciter,
    required Moshaf moshaf,
    required int surah,
    void Function(double progress)? onProgress,
  }) async {
    final dir = await _downloadDir();
    final file = File('${dir.path}/${reciter.id}_${moshaf.id}_$surah.mp3');
    if (await file.exists()) {
      onProgress?.call(1);
      return file;
    }
    final response = await http.Client().send(
      http.Request('GET', Uri.parse(moshaf.urlFor(surah))),
    );
    if (response.statusCode >= 400) {
      throw Exception('تعذّر تحميل السورة (${response.statusCode})');
    }
    final total = response.contentLength ?? 0;
    var received = 0;
    final sink = file.openWrite();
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
    return file;
  }

  Future<Directory> _downloadDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/surahs');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}
