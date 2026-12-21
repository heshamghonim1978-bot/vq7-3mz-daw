import 'dart:convert';

import 'package:http/http.dart' as http;

class TafsirSource {
  const TafsirSource({required this.id, required this.name, required this.slug, required this.author});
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

class TafsirService {
  TafsirService._();
  static final TafsirService instance = TafsirService._();

  final Map<String, String> _cache = {};

  Future<String> fetch(TafsirSource source, int surah, int ayah) async {
    final key = '${source.slug}:$surah:$ayah';
    final cached = _cache[key];
    if (cached != null) return cached;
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
    _cache[key] = text;
    return text;
  }

  static String _stripHtml(String input) =>
      input.replaceAll(RegExp(r'<[^>]*>'), '').trim();
}
