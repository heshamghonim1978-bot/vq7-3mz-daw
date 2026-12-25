import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// ترجمة معاني القرآن بالإنجليزية — محمد مارمادوك بيكثال (1930).
///
/// المصدر: alquran.cloud (edition en.pickthall) والنص من مشروع Tanzil.
/// بيكثال متوفى 1936، والنص ملك عام. الترجمة تُعرض بوصفها ترجمة معانٍ،
/// مش نص القرآن.
class TranslationRepository {
  TranslationRepository._();
  static final TranslationRepository instance = TranslationRepository._();

  static const translator = 'محمد مارمادوك بيكثال';
  static const translatorEn = 'Mohammed Marmaduke William Pickthall';
  static const year = 1930;
  static const languageName = 'الإنجليزية';

  List<List<String>> _surahs = const [];
  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final raw =
        await rootBundle.loadString('assets/quran/translation_en_pickthall.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _surahs = (data['surahs'] as List)
        .cast<Map<String, dynamic>>()
        .map((s) => (s['ayahs'] as List).cast<String>())
        .toList(growable: false);
    _loaded = true;
  }

  /// ترجمة آية واحدة، أو null لو مش متاحة.
  String? ayah(int surah, int ayah) {
    if (surah < 1 || surah > _surahs.length) return null;
    final list = _surahs[surah - 1];
    if (ayah < 1 || ayah > list.length) return null;
    return list[ayah - 1];
  }
}
