import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/screens/tasbih_screen.dart';

void main() {
  testWidgets('المسبحة: العدّاد بيزيد بالضغط وبيتصفّر', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TasbihScreen()));
    await tester.pumpAndSettle();

    expect(find.text('0'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('tasbih_tap')));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tasbih_tap')));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    await tester.ensureVisible(find.text('تصفير'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تصفير'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsWidgets);
  });

  testWidgets('المسبحة: اختيار الهدف بيتغيّر ويظهر', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TasbihScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('99'));
    await tester.pumpAndSettle();
    expect(find.text('الهدف 99'), findsOneWidget);
  });
}
