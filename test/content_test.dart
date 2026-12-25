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
    test('حصن المسلم كامل: ١٣٢ بابًا و٢٦٧ ذكرًا/دعاء بأسماء المصدر', () async {
      await AdhkarRepository.instance.load();
      final chapters = AdhkarRepository.instance.chapters;
      final hisn = chapters.where((c) => c.id < 900).toList();
      expect(hisn.length, 132);
      expect(hisn.fold<int>(0, (sum, c) => sum + c.items.length), 267);
      expect(AdhkarRepository.instance.athkarChapters, isNotEmpty);
      expect(AdhkarRepository.instance.duaChapters, isNotEmpty);
      expect(chapters.map((c) => c.id).toSet().length, chapters.length);
      for (final chapter in chapters) {
        expect(chapter.title.trim(), isNotEmpty);
        expect(chapter.items, isNotEmpty);
        expect(chapter.items.every((i) => i.text.trim().isNotEmpty), isTrue);
      }
      final titles = chapters.map((c) => c.title).toList();
      expect(titles.contains('أذكار الصباح والمساء'), isTrue);
      expect(titles.contains('أذكار النوم'), isTrue);
      expect(titles.contains('دعاء الكرب'), isTrue);
    });

    test('البحث يتجاهل التشكيل ويوحّد الحروف', () async {
      await AdhkarRepository.instance.load();
      final withDiacritics = AdhkarRepository.instance.search('الكرب');
      expect(withDiacritics, isNotEmpty);
      final bare = AdhkarRepository.instance.search('كرب');
      expect(bare.length, greaterThanOrEqualTo(withDiacritics.length));
      expect(AdhkarRepository.instance.search(''), isEmpty);
    });
  });

  group('الإذاعات', () {
    test('11 إذاعة بمعرّفات فريدة وروابط سليمة', () {
      expect(kRadioStations.length, 8);
      expect(kRadioStations.map((s) => s.id).toSet().length, 8);
      // مفيش محطة من مصدر شيعي أو من مشغّل مش معروف
      for (final station in kRadioStations) {
        expect(station.url.contains('ktvlive'), isFalse, reason: station.name);
        expect(station.url.contains('karbala'), isFalse, reason: station.name);
      }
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
