import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/library_catalog.dart';
import '../data/library_repository.dart' show BookSection;

/// تحميل كتب المكتبة مرة واحدة، كل كتاب بضغطة من المستخدم بعد ما يشوف حجمه.
///
/// مفيش تحميل تلقائي ولا في الخلفية: الخدمة بتشتغل بس لما الشاشة تطلب كتابًا
/// بعينه، والملف بينزل مضغوط (gzip) ويفضل مضغوطًا على الجهاز، ويتفك وقت القراءة.
class LibraryDownloadService {
  LibraryDownloadService._();

  static final LibraryDownloadService instance = LibraryDownloadService._();

  /// نفس الملفات في مكانين: المستودع مباشرة، وشبكة توصيل أسرع كاحتياطي.
  static const List<String> _bases = [
    'https://raw.githubusercontent.com/heshamghonim1978-bot/vq7-3mz-daw/library-data/books',
    'https://cdn.jsdelivr.net/gh/heshamghonim1978-bot/vq7-3mz-daw@library-data/books',
  ];

  /// نسخة صيغة ملفات الكتب. تتغيّر لما تُبنى الملفات من جديد، فيتنزّل الكتاب
  /// المحدَّث بدل أن يبقى القديم على الجهاز.
  static const int dataVersion = 2;

  final Map<String, List<BookSection>> _cache = {};
  final List<String> _cacheOrder = [];

  Future<Directory> _dir() async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory('${root.path}/library');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _file(String id) async =>
      File('${(await _dir()).path}/$id.v$dataVersion.json.gz');

  Future<bool> isDownloaded(String id) async => (await _file(id)).exists();

  /// الكتب المحمّلة وأحجامها على الجهاز.
  Future<Map<String, int>> downloaded() async {
    final dir = await _dir();
    final out = <String, int>{};
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.path.split('/').last;
      if (!name.endsWith('.json.gz')) continue;
      if (!name.endsWith('.v$dataVersion.json.gz')) {
        // ملف من نسخة قديمة من صيغة البيانات: يُحذف حتى لا يشغل مساحة بلا فائدة.
        try {
          await entity.delete();
        } catch (_) {}
        continue;
      }
      final stem = name.substring(0, name.length - '.json.gz'.length);
      out[stem.split('.v').first] = await entity.length();
    }
    return out;
  }

  /// تحميل كتاب واحد. بيرمي استثناء لو فشل الاتنين.
  Future<void> download(
    CatalogBook book, {
    void Function(double progress)? onProgress,
  }) async {
    final file = await _file(book.id);
    if (await file.exists()) return;
    Object? lastError;
    for (final base in _bases) {
      try {
        final request = http.Request('GET', Uri.parse('$base/${book.id}.json.gz'));
        final response = await http.Client().send(request);
        if (response.statusCode != 200) {
          lastError = 'HTTP ${response.statusCode}';
          continue;
        }
        final total = response.contentLength ?? book.sizeBytes;
        final bytes = <int>[];
        await for (final chunk in response.stream) {
          bytes.addAll(chunk);
          if (total > 0) {
            onProgress?.call((bytes.length / total).clamp(0.0, 1.0));
          }
        }
        final decoded = gzip.decode(bytes);
        // التحقق قبل الحفظ: لازم JSON فيه أبواب، وإلا الملف تالف.
        final parsed = jsonDecode(utf8.decode(decoded)) as Map<String, Object?>;
        final sections = (parsed['sections'] as List? ?? const []);
        if (sections.isEmpty) {
          lastError = 'الملف وصل فاضي';
          continue;
        }
        final temp = File('${file.path}.part');
        await temp.writeAsBytes(bytes, flush: true);
        await temp.rename(file.path);
        _remember(book.id, _parse(parsed));
        onProgress?.call(1);
        return;
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('تعذّر تحميل «${book.title}»: $lastError');
  }

  /// أبواب الكتاب المحمّل، أو null لو مش محمّل.
  Future<List<BookSection>?> sections(String id) async {
    final cached = _cache[id];
    if (cached != null) return cached;
    final file = await _file(id);
    if (!await file.exists()) return null;
    final decoded = jsonDecode(utf8.decode(gzip.decode(await file.readAsBytes())));
    final sections = _parse(decoded as Map<String, Object?>);
    _remember(id, sections);
    return sections;
  }

  List<BookSection> _parse(Map<String, Object?> parsed) {
    return (parsed['sections'] as List? ?? const [])
        .whereType<Map>()
        .map((section) => BookSection(
              title: (section['t'] ?? '').toString(),
              text: (section['x'] ?? '').toString(),
            ))
        .where((section) => section.text.isNotEmpty)
        .toList(growable: false);
  }

  void _remember(String id, List<BookSection> sections) {
    _cache[id] = sections;
    _cacheOrder.remove(id);
    _cacheOrder.add(id);
    while (_cacheOrder.length > 2) {
      _cache.remove(_cacheOrder.removeAt(0));
    }
  }

  Future<void> delete(String id) async {
    final file = await _file(id);
    if (await file.exists()) await file.delete();
    _cache.remove(id);
    _cacheOrder.remove(id);
  }

  Future<int> diskUsage() async {
    final files = await downloaded();
    var total = 0;
    for (final bytes in files.values) {
      total += bytes;
    }
    return total;
  }
}
