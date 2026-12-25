import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/cities.dart';
import 'package:noor_quran/data/hijri_calendar.dart';
import 'package:noor_quran/data/prayer_times.dart';
import 'package:noor_quran/services/prayer_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('قائمة المدن: مصر والعالم العربي بإحداثيات صالحة', () {
    expect(kCities.length, greaterThan(80));
    for (final city in kCities) {
      expect(city.name.trim(), isNotEmpty);
      expect(city.latitude.abs() <= 90, isTrue, reason: city.name);
      expect(city.longitude.abs() <= 180, isTrue, reason: city.name);
      expect(city.name, isNot(contains('—')));
    }
    final egypt = kCities.where((c) => c.country == 'EG').toList();
    expect(egypt.length, greaterThanOrEqualTo(25));
    expect(egypt.map((c) => c.name), contains('القاهرة'));
    expect(egypt.map((c) => c.name), contains('أسيوط'));
    expect(kCities.map((c) => c.country).toSet().length, greaterThan(10));
  });

  test('أقرب مدينة لموقع القاهرة هي القاهرة', () {
    final nearest =
        PrayerController.instance.nearestCity(30.0444, 31.2357);
    expect(nearest, isNotNull);
    expect(nearest!.name, 'القاهرة');
  });

  test('أقرب مدينة لموقع بعيد جدًا ترجع null بدل تخمين', () {
    final nearest = PrayerController.instance.nearestCity(64.1, -21.9);
    expect(nearest, isNull);
  });

  test('التقويم: الهجري والميلادي معًا', () {
    final hijri = HijriCalendar.instance.hijriOf(DateTime(2026, 12, 26));
    expect(HijriDate.monthNames[hijri.month - 1], isNotEmpty);
    expect(hijri.year, greaterThan(1400));
  });
}
