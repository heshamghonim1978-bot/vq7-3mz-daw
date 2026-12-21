import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/hadith_repository.dart';
import 'package:noor_quran/data/hijri_calendar.dart';
import 'package:noor_quran/data/prayer_times.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('الحديث', () {
    test('الأربعون النووية: 42 حديثًا وأولها حديث النيات', () async {
      final book = kHadithBooks.firstWhere((b) => b.id == 'nawawi40');
      final hadiths = await HadithRepository.instance.load(book);
      expect(hadiths.length, 42);
      expect(hadiths.first.number, 1);
      final firstHits = HadithRepository.instance.search(hadiths, 'إنما الأعمال بالنيات');
      expect(firstHits, isNotEmpty);
      expect(firstHits.first.number, 1);
      expect(hadiths.every((h) => h.text.trim().isNotEmpty), isTrue);
    });

    test('الأحاديث القدسية: 40 حديثًا', () async {
      final book = kHadithBooks.firstWhere((b) => b.id == 'qudsi40');
      final hadiths = await HadithRepository.instance.load(book);
      expect(hadiths.length, 40);
    });

    test('البحث في الأحاديث يتجاهل التشكيل', () async {
      final book = kHadithBooks.firstWhere((b) => b.id == 'nawawi40');
      final hadiths = await HadithRepository.instance.load(book);
      final hits = HadithRepository.instance.search(hadiths, 'النيات');
      expect(hits, isNotEmpty);
    });

    test('الكتب المحمّلة من النت معرّفة برابط وأرقامها معلنة', () {
      for (final book in kHadithBooks.where((b) => !b.bundled)) {
        expect(book.url, isNotNull);
        expect(book.url, startsWith('https://'));
        expect(book.count, greaterThan(1000));
      }
    });
  });

  group('التقويم الهجري', () {
    test('شهر هجري له 29 أو 30 يومًا', () {
      final hijri = HijriCalendar.instance.hijriOf(DateTime.now());
      final month = HijriCalendar.instance.monthOf(hijri.year, hijri.month);
      expect(month.days.length, inInclusiveRange(29, 30));
    });

    test('أيام الشهر كلها متتابعة وبالشهر الصحيح', () {
      final hijri = HijriCalendar.instance.hijriOf(DateTime.now());
      final month = HijriCalendar.instance.monthOf(hijri.year, hijri.month);
      for (var i = 1; i < month.days.length; i++) {
        expect(month.days[i].difference(month.days[i - 1]).inDays, 1);
      }
      expect(HijriCalendar.instance.hijriOf(month.days.first).month, hijri.month);
    });

    test('لكل مناسبة تاريخ قادم في المستقبل', () {
      for (final event in kIslamicEvents) {
        final date = HijriCalendar.instance.nextOccurrence(event);
        expect(date, isNotNull, reason: event.title);
        expect(
          date!.isAfter(DateTime.now().subtract(const Duration(days: 1))),
          isTrue,
          reason: event.title,
        );
      }
    });

    test('المناسبات معرّفة بشهر ويوم هجريين صحيحين', () {
      for (final event in kIslamicEvents) {
        expect(event.hijriMonth, inInclusiveRange(1, 12));
        expect(event.hijriDay, inInclusiveRange(1, 30));
        expect(HijriDate.monthNames[event.hijriMonth - 1], isNotEmpty);
      }
    });
  });
}
