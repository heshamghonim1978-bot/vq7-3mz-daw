import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/screens/tasbih_screen.dart';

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

  testWidgets('المسبحة: اختيار الهدف بيتغيّر ويظهر', (tester) async {
    await pumpTasbih(tester);

    await tester.tap(find.text('99'));
    await tester.pumpAndSettle();
    expect(find.text('الهدف 99'), findsOneWidget);
  });

  testWidgets('المسبحة: كل أزرار الاختيار بيعرضوا قيمهم مش فاضيين', (tester) async {
    await pumpTasbih(tester);
    for (final value in ['33', '99', '100', '1000']) {
      expect(find.text(value), findsOneWidget, reason: 'هدف $value');
    }
    for (final value in ['0.75x', '1.0x']) {
      expect(find.text(value), findsNothing);
    }
  });
}
