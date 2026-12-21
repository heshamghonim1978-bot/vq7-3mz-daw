import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'quran_repository.dart';

class TafsirSource {
  const TafsirSource({
    required this.id,
    required this.name,
    required this.slug,
    required this.author,
  });

  final String id;
  final String name;
  final String slug;
  final String author;
}

/// تفسيران سنيّان معتمدان، كل واحد مسمّى بمصدره في الواجهة.
const List<TafsirSource> kTafsirSources = [
  TafsirSource(
    id: 'muyassar',
    name: 'التفسير الميسر',
    slug: 'ar-tafsir-muyassar',
    author: 'مجمع الملك فهد لطباعة المصحف الشريف',
  ),
  TafsirSource(
    id: 'saadi',
    name: 'تفسير السعدي',
    slug: 'ar-tafseer-al-saddi',
    author: 'عبد الرحمن بن ناصر السعدي',
  ),
];

/// يجيب التفسير من الشبكة مرة واحدة، ويحفظه على الجهاز لكل سورة،
/// فيعمل بعدها بدون إنترنت.
class TafsirService {
  TafsirService._();
  static final TafsirService instance = TafsirService._();

  final Map<String, String> _memory = {};

  Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/tafsir');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _surahFile(TafsirSource source, int surah) async {
    final dir = await _dir();
    return File('${dir.path}/${source.slug}_$surah.json');
  }

  Future<bool> isSurahSaved(TafsirSource source, int surah) async =>
      (await _surahFile(source, surah)).exists();

  Future<void> deleteSurah(TafsirSource source, int surah) async {
    final file = await _surahFile(source, surah);
    if (await file.exists()) await file.delete();
    _memory.removeWhere((key, _) => key.startsWith('${source.slug}:$surah:'));
  }

  /// تحميل تفسير سورة كاملة وحفظه. يرجّع عدد الآيات المحفوظة.
  Future<int> downloadSurah(
    TafsirSource source,
    int surah, {
    void Function(double progress)? onProgress,
  }) async {
    final ayahCount = QuranRepository.instance.surah(surah).ayahCount;
    final saved = <String, String>{};
    var done = 0;
    for (var ayah = 1; ayah <= ayahCount; ayah++) {
      final text = await _fetchFromNetwork(source, surah, ayah);
      saved['$ayah'] = text;
      done++;
      onProgress?.call(done / ayahCount);
    }
    final file = await _surahFile(source, surah);
    await file.writeAsString(jsonEncode(saved));
    saved.forEach((ayah, text) {
      _memory['${source.slug}:$surah:$ayah'] = text;
    });
    return saved.length;
  }

  Future<String> fetch(TafsirSource source, int surah, int ayah) async {
    final key = '${source.slug}:$surah:$ayah';
    final cached = _memory[key];
    if (cached != null) return cached;

    final saved = await _readSaved(source, surah);
    final fromDisk = saved?['$ayah'];
    if (fromDisk != null) {
      _memory[key] = fromDisk;
      return fromDisk;
    }

    final text = await _fetchFromNetwork(source, surah, ayah);
    _memory[key] = text;
    return text;
  }

  Future<Map<String, String>?> _readSaved(TafsirSource source, int surah) async {
    final file = await _surahFile(source, surah);
    if (!await file.exists()) return null;
    try {
      final data = jsonDecode(await file.readAsString());
      if (data is Map<String, dynamic>) {
        return data.map((key, value) => MapEntry(key, value.toString()));
      }
    } catch (_) {
      // ملف تالف: يُعاد تحميله.
    }
    return null;
  }

  Future<String> _fetchFromNetwork(TafsirSource source, int surah, int ayah) async {
    final uri = Uri.parse(
      'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/${source.slug}/$surah/$ayah.json',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('تعذّر تحميل التفسير (${response.statusCode})');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final text = _stripHtml((body['text'] as String?) ?? '');
    if (text.isEmpty) throw Exception('لا يوجد نص تفسير لهذه الآية');
    return text;
  }

  static String _stripHtml(String input) =>
      input.replaceAll(RegExp(r'<[^>]*>'), '').trim();
}
