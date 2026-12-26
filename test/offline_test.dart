import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/adhkar_repository.dart';
import 'package:noor_quran/data/hadith_repository.dart';
import 'package:noor_quran/data/hijri_calendar.dart';
import 'package:noor_quran/data/prayer_times.dart';
import 'package:noor_quran/data/quran_repository.dart';

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    throw StateError('محاولة اتصال شبكة في مسار الإقلاع');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('المحتوى المدمج يُحمَّل بالكامل بدون أي طلب شبكة', () async {
    await HttpOverrides.runZoned(
      () async {
        await QuranRepository.instance.load();
        await AdhkarRepository.instance.load();
        final nawawi = kHadithBooks.firstWhere((b) => b.id == 'nawawi40');
        final hadiths = await HadithRepository.instance.load(nawawi);

        expect(QuranRepository.instance.surahs.length, 114);
        expect(AdhkarRepository.instance.categories.length, 139);
        expect(hadiths.length, 42);

        final times = PrayerTimes.compute(
          latitude: 30.0444,
          longitude: 31.2357,
          date: DateTime(2026, 12, 21),
          utcOffsetHours: 2,
        );
        expect(times[Prayer.fajr], isNotNull);

        final hijri = HijriCalendar.instance.hijriOf(DateTime(2026, 12, 21));
        expect(hijri.year, 1448);
        expect(HijriCalendar.instance.monthOf(hijri.year, hijri.month).days,
            isNotEmpty);
      },
      createHttpClient: (_) => throw StateError('محاولة اتصال شبكة في مسار الإقلاع'),
    );
  });

  test('الكتب المدمجة فقط هي اللي تشتغل بدون شبكة', () {
    final bundled = kHadithBooks.where((b) => b.bundled).map((b) => b.id).toSet();
    expect(bundled, {'nawawi40', 'qudsi40'});
    for (final book in kHadithBooks.where((b) => !b.bundled)) {
      expect(book.url, isNotNull);
    }
  });
}
