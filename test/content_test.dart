import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/adhkar_repository.dart';
import 'package:noor_quran/data/quran_repository.dart';
import 'package:noor_quran/data/radio_stations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('نص المصحف', () {
    test('يُحمَّل كاملًا: 114 سورة و6236 آية', () async {
      await QuranRepository.instance.load();
      final surahs = QuranRepository.instance.surahs;
      expect(surahs.length, 114);
      expect(surahs.map((s) => s.ayahCount).reduce((a, b) => a + b), 6236);
      expect(surahs.first.ayahCount, 7);
      expect(surahs[1].ayahCount, 286);
      expect(surahs.last.ayahCount, 6);
    });

    test('أول آية في البقرة لا تبدأ بالبسملة (منفصلة في الترويسة)', () async {
      await QuranRepository.instance.load();
      final ayah = QuranRepository.instance.ayah(2, 1);
      expect(ayah.contains('بِسْمِ'), isFalse);
      expect(ayah, contains('الٓمٓ'));
    });

    test('البحث يتجاهل التشكيل ويوحّد الألف', () async {
      await QuranRepository.instance.load();
      expect(QuranRepository.normalizeArabic('ٱلرَّحْمَٰنِ'), 'الرحمن');
      final hits = QuranRepository.instance.search('الرحمن');
      expect(hits.length, greaterThanOrEqualTo(40));
      expect(hits.every((h) => h.surah >= 1 && h.surah <= 114), isTrue);
    });
  });

  group('الأذكار', () {
    test('خمسة أقسام مطلوبة وكلها فيها أذكار', () async {
      await AdhkarRepository.instance.load();
      final titles = AdhkarRepository.instance.categories.map((c) => c.title).toList();
      expect(titles.length, 5);
      expect(titles.any((t) => t.contains('الصباح')), isTrue);
      expect(titles.any((t) => t.contains('النوم')), isTrue);
      expect(titles.any((t) => t.contains('الاستيقاظ')), isTrue);
      expect(titles.any((t) => t.contains('بعد السلام')), isTrue);
      for (final category in AdhkarRepository.instance.categories) {
        expect(category.items, isNotEmpty);
        expect(category.items.every((i) => i.text.trim().isNotEmpty), isTrue);
      }
    });
  });

  group('الإذاعات', () {
    test('12 إذاعة بمعرّفات فريدة وروابط سليمة', () {
      expect(kRadioStations.length, 12);
      expect(kRadioStations.map((s) => s.id).toSet().length, 12);
      for (final station in kRadioStations) {
        expect(station.url, startsWith('http'));
        expect(station.name.trim(), isNotEmpty);
        expect(station.country.trim(), isNotEmpty);
      }
    });

    test('لا توجد دول غير عربية في القائمة', () {
      const arab = {
        'مصر',
        'السعودية',
        'الإمارات',
        'البحرين',
        'الأردن',
        'الجزائر',
        'عُمان',
        'لبنان',
        'ليبيا',
        'تونس',
      };
      expect(kRadioStations.every((s) => arab.contains(s.country)), isTrue);
    });
  });
}
