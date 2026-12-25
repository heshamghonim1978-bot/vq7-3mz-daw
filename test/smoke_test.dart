import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/adhkar_repository.dart';
import 'package:noor_quran/data/dreams_repository.dart';
import 'package:noor_quran/data/hadith_repository.dart';
import 'package:noor_quran/data/hijri_calendar.dart';
import 'package:noor_quran/data/library_repository.dart';
import 'package:noor_quran/data/quran_channels.dart';
import 'package:noor_quran/data/quran_repository.dart';
import 'package:noor_quran/data/radio_stations.dart';
import 'package:noor_quran/data/riwayat_repository.dart';
import 'package:noor_quran/data/tafsir_repository.dart';

/// اختبار دخان: كل قسم في التطبيق لازم يكون وراه محتوى حقيقي،
/// عشان مايفتحش على شاشة فاضية.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('المصحف: ١١٤ سورة و٦٢٣٦ آية', () async {
    await QuranRepository.instance.load();
    expect(QuranRepository.instance.surahs.length, 114);
    var total = 0;
    for (var s = 1; s <= 114; s++) {
      final surah = QuranRepository.instance.surah(s);
      expect(surah.ayahs, isNotEmpty, reason: 'سورة $s');
      expect(surah.ayahs.every((a) => a.trim().isNotEmpty), isTrue);
      total += surah.ayahCount;
    }
    expect(total, 6236);
  });

  test('الأذكار: التبويبان فيهم أبواب وبنود', () async {
    await AdhkarRepository.instance.load();
    expect(AdhkarRepository.instance.athkarChapters, isNotEmpty);
    expect(AdhkarRepository.instance.duaChapters, isNotEmpty);
    final all = [
      ...AdhkarRepository.instance.athkarChapters,
      ...AdhkarRepository.instance.duaChapters,
    ];
    expect(all.length, greaterThan(100));
    expect(all.every((c) => c.items.isNotEmpty), isTrue);
    expect(AdhkarRepository.tasbihPhrases, isNotEmpty);
  });

  test('الحديث: كل كتاب له عدد أحاديث معروف', () {
    expect(kHadithBooks, isNotEmpty);
    for (final book in kHadithBooks) {
      expect(book.title.trim(), isNotEmpty);
      expect(book.count, greaterThan(0));
    }
  });

  test('الإذاعات والقنوات: كل عنصر له رابط', () {
    expect(kRadioStations, isNotEmpty);
    for (final station in kRadioStations) {
      expect(station.url.trim(), isNotEmpty);
      expect(station.name.trim(), isNotEmpty);
    }
    expect(kQuranChannels, isNotEmpty);
    for (final channel in kQuranChannels) {
      expect(channel.url, startsWith('https://'));
    }
  });

  test('التقويم: مناسبات هجرية معرّفة', () {
    expect(kIslamicEvents, isNotEmpty);
    for (final event in kIslamicEvents) {
      expect(event.title.trim(), isNotEmpty);
      expect(event.hijriMonth, inInclusiveRange(1, 12));
      expect(event.hijriDay, inInclusiveRange(1, 30));
    }
  });

  test('الأحلام والمكتبة: كتب بأقسامها', () async {
    await DreamsRepository.instance.load();
    expect(DreamsRepository.instance.books.length, 2);
    expect(DreamsRepository.instance.books.every((b) => b.sections.length > 20),
        isTrue);
    await LibraryRepository.instance.load();
    expect(LibraryRepository.instance.books.length, 5);
    expect(LibraryRepository.instance.books.every((b) => b.sections.isNotEmpty),
        isTrue);
  });

  test('التفسير والروايات: محتوى موجود', () async {
    await TafsirRepository.instance.load();
    var withTafsir = 0;
    for (var s = 1; s <= 114; s++) {
      final count = QuranRepository.instance.surah(s).ayahCount;
      for (var a = 1; a <= count; a++) {
        if (TafsirRepository.instance.forAyah(s, a) != null) withTafsir++;
      }
    }
    expect(withTafsir, greaterThan(5900));
    await RiwayatRepository.instance.load();
    for (final entry in RiwayatRepository.available) {
      final riwaya = RiwayatRepository.instance.byId(entry.id);
      expect(riwaya, isNotNull);
      expect(riwaya!.surahs.length, 114);
      expect(riwaya.ayahCount, greaterThan(6000));
    }
  });
}
