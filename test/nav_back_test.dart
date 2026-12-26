import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/nav.dart';

void main() {
  testWidgets('الرجوع من شاشة داخل قسم يرجع للرئيسية لا لقائمة القسم',
      (tester) async {
    var homeRequests = 0;
    void listener() => homeRequests++;
    homeTabRequest.addListener(listener);
    addTearDown(() => homeTabRequest.removeListener(listener));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('الرئيسية'),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      noorRoute<void>(
                        Scaffold(
                          appBar: AppBar(title: const Text('قسم')),
                          body: Builder(
                            builder: (inner) => TextButton(
                              onPressed: () => Navigator.of(inner).push(
                                noorRoute<void>(
                                  const Scaffold(body: Text('شاشة أعمق')),
                                ),
                              ),
                              child: const Text('أعمق'),
                            ),
                          ),
                        ),
                      ),
                    ),
                    child: const Text('افتح القسم'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('افتح القسم'));
    await tester.pumpAndSettle();
    expect(find.text('قسم'), findsOneWidget);

    await tester.tap(find.text('أعمق'));
    await tester.pumpAndSettle();
    expect(find.text('شاشة أعمق'), findsOneWidget);

    // زر/إيماءة الرجوع من الشاشة الأعمق: ترجع للرئيسية مباشرة.
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('قسم'), findsNothing);
    expect(find.text('شاشة أعمق'), findsNothing);
    expect(homeRequests, greaterThan(0));
  });
}
