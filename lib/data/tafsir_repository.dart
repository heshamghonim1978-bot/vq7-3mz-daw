import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// تفسير آية واحدة من تفسير مسمّى.
class TafsirEntry {
  const TafsirEntry({required this.text, required this.present});

  final String text;
  final bool present;
}

/// تفسير الجلالين مدمج في التطبيق، منقول كما هو من مصدره.
///
/// المصدر: المكتبة الوقفية العالمية للقرآن (QUL — qul.tarteel.ai) عبر مستودع
/// spa5k/tafsir_api. النص منقول حرفيًا بدون تعديل، وكل مدخل مربوط بالسورة
/// ورقم الآية من المصدر نفسه (مش بترتيب تخميني).
class TafsirRepository {
  TafsirRepository._();

  static final TafsirRepository instance = TafsirRepository._();

  static const String id = 'jalalayn';
  static const String title = 'تفسير الجلالين';
  static const String author =
      'جلال الدين المحلي (ت 864هـ) وجلال الدين السيوطي (ت 911هـ)';
  static const String sourceName =
      'المكتبة الوقفية العالمية للقرآن (QUL — qul.tarteel.ai)';

  List<List<String>> _surahs = const [];
  bool _loaded = false;

  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/tafsir/jalalayn.json');
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    _surahs = (decoded['surahs'] as List? ?? const [])
        .whereType<List>()
        .map((surah) => surah.map((e) => e.toString()).toList(growable: false))
        .toList(growable: false);
    _loaded = true;
  }

  /// نص التفسير للآية، أو null لو المصدر مش فيه تفسير لها.
  String? forAyah(int surah, int ayah) {
    if (surah < 1 || surah > _surahs.length) return null;
    final list = _surahs[surah - 1];
    if (ayah < 1 || ayah > list.length) return null;
    final text = list[ayah - 1].trim();
    return text.isEmpty ? null : text;
  }
}
