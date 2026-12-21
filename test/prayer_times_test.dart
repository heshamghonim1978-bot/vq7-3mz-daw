import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/prayer_times.dart';

void main() {
  group('مواقيت الصلاة — القاهرة', () {
    // مرجع AlAdhan (طريقة الهيئة المصرية، method=5) ليوم 21 ديسمبر 2026.
    test('تطابق المرجع في حدود دقيقتين', () {
      final times = PrayerTimes.compute(
        latitude: 30.0444,
        longitude: 31.2357,
        date: DateTime(2026, 12, 21),
      );
      final expected = <Prayer, String>{
        Prayer.fajr: '05:14',
        Prayer.sunrise: '06:47',
        Prayer.dhuhr: '11:53',
        Prayer.asr: '14:41',
        Prayer.maghrib: '16:59',
        Prayer.isha: '18:23',
      };
      expected.forEach((prayer, value) {
        final actual = times[prayer]!;
        final parts = value.split(':').map(int.parse).toList();
        final target = DateTime(2026, 12, 21, parts[0], parts[1]);
        final diff = actual.difference(target).inMinutes.abs();
        expect(diff <= 2, isTrue, reason: '${prayer.arabic}: $actual مقابل $value');
      });
    });

    test('ترتيب الصلوات منطقي', () {
      final times = PrayerTimes.compute(
        latitude: 30.0444,
        longitude: 31.2357,
        date: DateTime(2026, 6, 21),
      );
      final order = [
        Prayer.fajr,
        Prayer.sunrise,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ].map((p) => times[p]!).toList();
      for (var i = 1; i < order.length; i++) {
        expect(order[i].isAfter(order[i - 1]), isTrue);
      }
    });
  });

  test('اتجاه القبلة من القاهرة ≈ 136 درجة', () {
    expect(qiblaBearing(30.0444, 31.2357), closeTo(136.14, 0.5));
  });

  test('اتجاه القبلة من مكة نحو الكعبة ≈ 0 درجة', () {
    final bearing = qiblaBearing(21.5, 39.8);
    expect(bearing < 3 || bearing > 357, isTrue);
  });

  test('تحويل التاريخ الهجري (حساب فلكي)', () {
    final hijri = HijriDate.fromGregorian(DateTime(2026, 12, 21));
    expect(hijri.year, 1448);
    expect(hijri.month, 7);
    expect(hijri.day, inInclusiveRange(10, 12));
  });
}
