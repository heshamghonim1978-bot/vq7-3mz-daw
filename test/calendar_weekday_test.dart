import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/hijri_calendar.dart';
import 'package:noor_quran/screens/calendar_screen.dart';
import 'package:noor_quran/core/dates.dart';
import 'package:noor_quran/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// أسماء الأيام كما تُكتب، مرتّبة على weekday في Dart (الاثنين = 1 … الأحد = 7).
const _names = {
  1: 'الاثنين',
  2: 'الثلاثاء',
  3: 'الأربعاء',
  4: 'الخميس',
  5: 'الجمعة',
  6: 'السبت',
  7: 'الأحد',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.load();
  });

  testWidgets('التقويم: اسم اليوم في الهيدر مطابق للتاريخ الميلادي', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen()));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final expected = _names[now.weekday]!;
    // الهيدر: «اليوم: السبت 26 ديسمبر 2026 — 16 رجب 1448هـ»
    expect(
      find.textContaining('اليوم: $expected ${now.day} '),
      findsOneWidget,
      reason: 'اليوم ${now.year}-${now.month}-${now.day} هو $expected',
    );
  });

  testWidgets('التقويم: صف رأس الأسبوع بأسماء الأيام كاملة بلا قطع',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CalendarScreen()));
    await tester.pumpAndSettle();
    for (final name in _names.values) {
      expect(find.text(name), findsWidgets, reason: 'اسم اليوم «$name»');
    }
    // لا اختصارات مقطوعة.
    for (final cut in ['سبت', 'أحد', 'اثن', 'ثلا', 'أرب', 'خمي', 'جمع']) {
      expect(find.text(cut), findsNothing, reason: 'الاختصار «$cut» اتشال');
    }
  });

  test('التقويم: تحويل التاريخ الهجري متصل مع الميلادي', () {
    final c = HijriCalendar.instance;
    final h = c.hijriOf(DateTime(2026, 12, 26));
    expect(h.year, 1448);
    expect(h.month, 7);
    expect(h.day, 16);
    final month = c.monthOf(h.year, h.month);
    expect(month.days.first.isAfter(DateTime(2026, 12, 1)), isTrue);
    expect(month.days.last.isBefore(DateTime(2027, 1, 15)), isTrue);
    // اليوم نفسه داخل شهره.
    expect(month.days.any((d) => d.year == 2026 && d.month == 12 && d.day == 26),
        isTrue);
  });

  test('أسماء الأيام: كل يوم في ٢٠٢٦ معروف باسمه الصحيح', () {
    // تواريخ مذكورة في تقرير المستخدم، وأخرى متفرقة تغطي الأسبوع كله.
    final cases = {
      DateTime(2026, 12, 26): 'السبت',
      DateTime(2026, 12, 27): 'الأحد',
      DateTime(2026, 12, 28): 'الاثنين',
      DateTime(2026, 12, 29): 'الثلاثاء',
      DateTime(2026, 12, 30): 'الأربعاء',
      DateTime(2026, 12, 31): 'الخميس',
      DateTime(2027, 1, 1): 'الجمعة',
      DateTime(2026, 10, 13): 'الثلاثاء',
      DateTime(2026, 11, 7): 'السبت',
      DateTime(2026, 11, 6): 'الجمعة',
    };
    cases.forEach((date, name) {
      expect(arabicWeekdayName(date), name,
          reason: '${date.year}-${date.month}-${date.day}');
      expect(saturdayFirstWeekdayName(date), name,
          reason: 'صف التقويم ${date.year}-${date.month}-${date.day}');
    });
  });

  test('ترتيب صف التقويم يبدأ بالسبت وينتهي بالجمعة', () {
    expect(arabicWeekdaysSaturdayFirst.first, 'السبت');
    expect(arabicWeekdaysSaturdayFirst.last, 'الجمعة');
    final sat = DateTime(2026, 12, 26);
    expect(saturdayFirstWeekdayIndex(sat), 0);
    expect(saturdayFirstWeekdayIndex(DateTime(2026, 12, 25)), 6);
  });
}
