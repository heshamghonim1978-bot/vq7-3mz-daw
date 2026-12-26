import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/design.dart';

void main() {
  testWidgets('TvTap يستجيب لزر الريموت (ActivateIntent) لا للمس وحده',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: TvTap(
              autofocus: true,
              circle: true,
              label: 'اختبار',
              onTap: () => taps++,
              child: const SizedBox(width: 120, height: 120),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(taps, 1, reason: 'الريموت يجب أن يشغّل الزر');
  });

  testWidgets('TvTap يرسم إطار تركيز ظاهرًا عند تحديده', (tester) async {
    // على التلفاز يدخل Flutter وضع «التركيز بالريموت» بعد أول ضغطة زر.
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: TvTap(
              autofocus: true,
              label: 'اختبار',
              onTap: () {},
              child: const SizedBox(width: 120, height: 60),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(TvTap),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.border, isNotNull);
    expect(
      (decoration.border as Border).top.color,
      AppPalette.gold,
      reason: 'الإطار الذهبي يبيّن العنصر المحدد بالريموت',
    );
  });

  testWidgets('isTvLayout يعرف مقاس التلفاز ولا يخلطه بالجوال', (tester) async {
    late bool tv;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            tv = isTvLayout(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(tv, isFalse, reason: 'مقاس الجوال الافتراضي في الاختبار ليس تلفازًا');
  });
}
