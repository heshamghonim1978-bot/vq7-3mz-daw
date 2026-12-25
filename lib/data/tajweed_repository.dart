import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// نص القرآن بالتجويد الملوَّن (عثماني، حفص).
///
/// المصدر: api.quran.com v4 — uthmani_tajweed، ودي نفس رسم المصحف العثماني
/// المستخدم في التطبيق. العلامات داخل النص زي [ham_wasl[ٱ] بتتحول لألوان
/// بقواعد معروفة في [TajweedText].
class TajweedRepository {
  TajweedRepository._();

  static final TajweedRepository instance = TajweedRepository._();

  static const String sourceName = 'api.quran.com — uthmani_tajweed';

  List<List<String>> _surahs = const [];
  bool _loaded = false;

  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/quran/tajweed.json');
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    _surahs = (decoded['surahs'] as List? ?? const [])
        .whereType<List>()
        .map((surah) => surah.map((e) => e.toString()).toList(growable: false))
        .toList(growable: false);
    _loaded = true;
  }

  /// نص الآية بعلامات التجويد، أو null لو مش متاح.
  String? markup(int surah, int ayah) {
    if (surah < 1 || surah > _surahs.length) return null;
    final list = _surahs[surah - 1];
    if (ayah < 1 || ayah > list.length) return null;
    return list[ayah - 1];
  }
}
