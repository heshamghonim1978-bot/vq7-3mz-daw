import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/notification_plan.dart';
import 'package:noor_quran/data/prayer_times.dart';

Map<Prayer, DateTime> dayTimes(DateTime day) => {
      Prayer.fajr: DateTime(day.year, day.month, day.day, 5, 10),
      Prayer.sunrise: DateTime(day.year, day.month, day.day, 6, 35),
      Prayer.dhuhr: DateTime(day.year, day.month, day.day, 12, 5),
      Prayer.asr: DateTime(day.year, day.month, day.day, 15, 20),
      Prayer.maghrib: DateTime(day.year, day.month, day.day, 17, 55),
      Prayer.isha: DateTime(day.year, day.month, day.day, 19, 25),
    };

void main() {
  final day = DateTime(2026, 12, 25);

  group('ساعات الهدوء', () {
    test('نافذة عادية لا تشمل منتصف النهار', () {
      const quiet = QuietHours(startMinute: 13 * 60, endMinute: 15 * 60);
      expect(quiet.contains(DateTime(2026, 12, 25, 14, 0)), isTrue);
      expect(quiet.contains(DateTime(2026, 12, 25, 12, 0)), isFalse);
      expect(quiet.contains(DateTime(2026, 12, 25, 15, 0)), isFalse);
    });

    test('نافذة تعبر منتصف الليل', () {
      const quiet = QuietHours(startMinute: 22 * 60 + 30, endMinute: 5 * 60);
      expect(quiet.contains(DateTime(2026, 12, 25, 23, 0)), isTrue);
      expect(quiet.contains(DateTime(2026, 12, 25, 2, 0)), isTrue);
      expect(quiet.contains(DateTime(2026, 12, 25, 5, 0)), isFalse);
      expect(quiet.contains(DateTime(2026, 12, 25, 12, 0)), isFalse);
    });

    test('تعطيل الساعات الهادئة', () {
      const quiet = QuietHours(startMinute: 0, endMinute: 0);
      expect(quiet.contains(DateTime(2026, 12, 25, 0, 0)), isFalse);
    });
  });

  group('خطة الإشعارات', () {
    test('تنبيهات الأذكار داخل ساعات الهدوء لا تُجدول', () {
      final plan = buildDailyPlan(
        day: day,
        times: dayTimes(day),
        settings: const PlanSettings(
          athkarMinutes: [7 * 60, 23 * 60],
          quiet: QuietHours(startMinute: 22 * 60, endMinute: 5 * 60),
          beforeMinutes: 0,
          afterMinutes: 0,
        ),
      );
      final athkar = plan.where((n) => n.kind == ReminderKind.athkar).toList();
      expect(athkar.length, 1);
      expect(athkar.single.when.hour, 7);
    });

    test('الأذان يُجدول لكل صلاة مفعّلة فقط، وغير متأثر بساعات الهدوء افتراضيًا', () {
      final plan = buildDailyPlan(
        day: day,
        times: dayTimes(day),
        settings: const PlanSettings(
          quiet: QuietHours(startMinute: 0, endMinute: 23 * 60 + 59),
          beforeMinutes: 0,
          afterMinutes: 0,
        ),
      );
      final adhan = plan.where((n) => n.kind == ReminderKind.adhan).toList();
      expect(adhan.length, 5);
      expect(adhan.every((n) => n.playSound), isTrue);
    });

    test('كتم الأذان في ساعات الهدوء يجعل الإشعار صامتًا لا ملغيًا', () {
      final plan = buildDailyPlan(
        day: day,
        times: dayTimes(day),
        settings: const PlanSettings(
          quiet: QuietHours(startMinute: 4 * 60, endMinute: 6 * 60),
          muteAdhanInQuietHours: true,
          beforeMinutes: 0,
          afterMinutes: 0,
        ),
      );
      final fajr = plan.firstWhere(
          (n) => n.kind == ReminderKind.adhan && n.when.hour == 5);
      expect(fajr.playSound, isFalse);
      expect(fajr.channelId, AdhanSound.silent.channelId);
    });

    test('تنبيه قبل الصلاة وبعدها بالدقائق المطلوبة', () {
      final plan = buildDailyPlan(
        day: day,
        times: dayTimes(day),
        settings: const PlanSettings(
          quiet: QuietHours(startMinute: 0, endMinute: 0),
          beforeMinutes: 15,
          afterMinutes: 10,
        ),
      );
      final before = plan.where((n) => n.kind == ReminderKind.beforePrayer).toList();
      final after = plan.where((n) => n.kind == ReminderKind.afterPrayer).toList();
      expect(before.length, 5);
      expect(after.length, 5);
      final beforeDhuhr = before.firstWhere((n) => n.when.hour == 11);
      expect(beforeDhuhr.when.minute, 50);
      final afterDhuhr = after.firstWhere((n) => n.when.hour == 12);
      expect(afterDhuhr.when.minute, 15);
    });

    test('المعرّفات فريدة عبر سبعة أيام، وما فيش تكرار لو تكرر نفس الوقت', () {
      const settings = PlanSettings(
        athkarMinutes: [6 * 60, 6 * 60, 18 * 60],
        beforeMinutes: 10,
        afterMinutes: 5,
      );
      final all = <PlannedNotification>[];
      for (var i = 0; i < NotificationIds.maxDaysAhead; i++) {
        final d = day.add(Duration(days: i));
        all.addAll(buildDailyPlan(
          day: d,
          times: dayTimes(d),
          settings: settings,
          dayIndex: i,
        ));
      }
      final ids = all.map((n) => n.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'معرّفات مكررة');
      final athkarPerDay =
          all.where((n) => n.kind == ReminderKind.athkar).length ~/
              NotificationIds.maxDaysAhead;
      expect(athkarPerDay, 2, reason: 'الوقت المكرر لازم يتحسب مرة واحدة');
    });

    test('الخطة مرتبة زمنيًا', () {
      final plan = buildDailyPlan(
        day: day,
        times: dayTimes(day),
        settings: const PlanSettings(athkarMinutes: [9 * 60], beforeMinutes: 15),
      );
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].when.isBefore(plan[i - 1].when), isFalse);
      }
    });
  });

  group('أدوات الوقت', () {
    test('تحويل ذهاب وعودة', () {
      expect(parseTimeOfDay('05:30'), 330);
      expect(formatTimeOfDay(330), '05:30');
      expect(parseTimeOfDay('24:00'), isNull);
      expect(parseTimeOfDay('نص'), isNull);
    });
  });
}
