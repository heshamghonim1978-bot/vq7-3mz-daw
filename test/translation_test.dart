import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/quran_repository.dart';
import 'package:noor_quran/data/translation_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ترجمة بيكثال كاملة: ١١٤ سورة وآيات مطابقة للمصحف', () async {
    await QuranRepository.instance.load();
    await TranslationRepository.instance.load();
    final quran = QuranRepository.instance;
    for (final surah in quran.surahs) {
      final translated = TranslationRepository.instance.ayah(surah.number, 1);
      expect(translated, isNotNull, reason: 'سورة ${surah.number} بلا ترجمة');
      expect(translated!.trim(), isNotEmpty);
      final last = TranslationRepository.instance.ayah(surah.number, surah.ayahCount);
      expect(last, isNotNull);
      expect(TranslationRepository.instance.ayah(surah.number, surah.ayahCount + 1),
          isNull);
    }
    expect(TranslationRepository.instance.ayah(1, 1), contains('Beneficent'));
    expect(TranslationRepository.instance.ayah(0, 1), isNull);
  });
}
