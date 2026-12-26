import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/design.dart';
import 'package:noor_quran/screens/calendar_screen.dart';
import 'package:noor_quran/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.load();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const CalendarScreen(),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('التقويم في RTL: السبت أول عمود من اليمين والجمعة آخر عمود شمالًا',
      (tester) async {
    await pump(tester);

    final sat = tester.getCenter(find.text('السبت').first);
    final sun = tester.getCenter(find.text('الأحد').first);
    final fri = tester.getCenter(find.text('الجمعة').first);

    expect(sat.dx, greaterThan(fri.dx),
        reason: 'السبت لازم يكون على يمين الجمعة في RTL');
    expect(sat.dx, greaterThan(sun.dx), reason: 'الأحد بعد السبت نحو الشمال');
    // السبت هو أبعد عمود لليمين: مفيش اسم يوم على يمينه.
    for (final name in ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة']) {
      expect(tester.getCenter(find.text(name).first).dx, lessThan(sat.dx),
          reason: '«$name» لازم يكون شمال السبت');
    }
  });

  testWidgets('التقويم: ١٦ رجب (٢٦ ديسمبر) واقع تحت عمود السبت', (tester) async {
    await pump(tester);

    final satX = tester.getCenter(find.text('السبت').first).dx;
    final cell = find.text('26 ديسمبر');
    expect(cell, findsOneWidget);
    final cellX = tester.getCenter(cell).dx;
    // نفس عمود السبت: الفرق أصغر من نصف عمود.
    final columnWidth = (satX - tester.getCenter(find.text('الجمعة').first).dx).abs() / 6;
    expect((cellX - satX).abs(), lessThan(columnWidth / 2),
        reason: 'الخلية ٢٦ ديسمبر لازم تكون في عمود السبت');
    expect(find.text('16'), findsWidgets);
  });
}
