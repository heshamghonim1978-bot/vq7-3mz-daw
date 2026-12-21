import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Surah {
  const Surah({
    required this.number,
    required this.name,
    required this.ayahs,
  });

  final int number;
  final String name;
  final List<String> ayahs;

  int get ayahCount => ayahs.length;
}

class AyahHit {
  const AyahHit(this.surah, this.ayah, this.text);
  final int surah;
  final int ayah;
  final String text;
}

/// يحمّل نص المصحف كاملًا (الرسم العثماني) من أصل مضمّن في التطبيق.
/// المصدر: Tanzil.net — quran-uthmani، رخصة CC BY 3.0، والنص لم يُعدَّل.
class QuranRepository {
  QuranRepository._();

  static final QuranRepository instance = QuranRepository._();

  List<Surah> _surahs = const [];
  List<List<String>> _normalized = const [];
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<Surah> get surahs => _surahs;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/quran.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final list = (data['surahs'] as List).cast<Map<String, dynamic>>();
    _surahs = list
        .map((e) => Surah(
              number: e['n'] as int,
              name: e['name'] as String,
              ayahs: (e['ayahs'] as List).cast<String>(),
            ))
        .toList(growable: false);
    _normalized = _surahs
        .map((s) => s.ayahs.map(normalizeArabic).toList(growable: false))
        .toList(growable: false);
    _loaded = true;
  }

  Surah surah(int number) => _surahs[number - 1];

  String ayah(int surahNumber, int ayahNumber) =>
      _surahs[surahNumber - 1].ayahs[ayahNumber - 1];

  /// بحث في كل آيات المصحف بعد تطبيع الحروف والحركات.
  List<AyahHit> search(String query, {int limit = 200}) {
    final q = normalizeArabic(query).trim();
    if (q.length < 2) return const [];
    final hits = <AyahHit>[];
    for (var s = 0; s < _normalized.length; s++) {
      final ayahs = _normalized[s];
      for (var a = 0; a < ayahs.length; a++) {
        if (ayahs[a].contains(q)) {
          hits.add(AyahHit(s + 1, a + 1, _surahs[s].ayahs[a]));
          if (hits.length >= limit) return hits;
        }
      }
    }
    return hits;
  }

  static const _diacritics = <int>[
    0x064B, 0x064C, 0x064D, 0x064E, 0x064F, 0x0650, 0x0651, 0x0652, //
    0x0653, 0x0654, 0x0655, 0x0656, 0x0657, 0x0658, 0x0670, 0x06D6,
    0x06D7, 0x06D8, 0x06D9, 0x06DA, 0x06DB, 0x06DC, 0x06DF, 0x06E0,
    0x06E1, 0x06E2, 0x06E3, 0x06E4, 0x06E7, 0x06E8, 0x06EA, 0x06EB,
    0x06EC, 0x06ED, 0x0640,
  ];

  /// يزيل التشكيل ويوحّد الألف والياء والتاء المربوطة لتسهيل البحث.
  static String normalizeArabic(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (_diacritics.contains(rune)) continue;
      switch (rune) {
        case 0x0622: // آ
        case 0x0623: // أ
        case 0x0625: // إ
        case 0x0671: // ٱ
          buffer.writeCharCode(0x0627);
          break;
        case 0x0649: // ى
          buffer.writeCharCode(0x064A);
          break;
        case 0x0629: // ة
          buffer.writeCharCode(0x0647);
          break;
        default:
          buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }
}
