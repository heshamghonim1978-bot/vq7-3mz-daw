import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/screens/tasbih_screen.dart';
import 'package:noor_quran/widgets/choice_dropdown.dart';

/// الشاشة طويلة، فبنجعل مساحة الاختبار كبيرة تكفي كل عناصرها.
Future<void> pumpTasbih(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1000, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const MaterialApp(home: TasbihScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('المسبحة: العدّاد بيزيد بالضغط وبيتصفّر', (tester) async {
    await pumpTasbih(tester);

    expect(find.text('0'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('tasbih_tap')));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tasbih_tap')));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('تصفير'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsWidgets);
  });

  testWidgets('المسبحة: اختيار الهدف من القائمة بيتغيّر ويظهر', (tester) async {
    await pumpTasbih(tester);
    // الحقل مقفول وبيبان فيه الاختيار الحالي، والضغط بيفتح القائمة
    await tester.tap(find.text('الهدف'));
    await tester.pumpAndSettle();
    for (final value in ['33', '99', '100', '1000']) {
      expect(find.text(value), findsWidgets, reason: 'هدف $value');
    }
    await tester.tap(find.text('33').last);
    await tester.pumpAndSettle();
    expect(find.text('الهدف 33'), findsOneWidget);
  });

  testWidgets('المسبحة: الحقل المقفول بيعرض القيمة الحالية والذكر', (tester) async {
    await pumpTasbih(tester);
    expect(find.text('الهدف'), findsOneWidget);
    expect(find.text('الذكر'), findsOneWidget);
    // القيمة الحالية والذكر المختار ظاهرين في الحقل المقفول
    expect(find.byType(ChoiceDropdown<int>), findsOneWidget);
    expect(find.byType(ChoiceDropdown<String>), findsOneWidget);
    expect(find.textContaining('الهدف '), findsOneWidget);
    expect(find.text('سُبْحَانَ اللَّهِ'), findsNWidgets(2));
  });
}
