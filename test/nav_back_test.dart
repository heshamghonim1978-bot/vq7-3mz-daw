import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/nav.dart';

/// شاشة قسم: جذر القسم اللي بيتفتح من الشبكة.
class _Section extends StatelessWidget {
  const _Section();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('قسم')),
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              noorRoute<void>(const _Chapter()),
            ),
            child: const Text('افتح الباب'),
          ),
        ),
      );
}

class _Chapter extends StatelessWidget {
  const _Chapter();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('باب')),
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              noorRoute<void>(const _Inside()),
            ),
            child: const Text('افتح شاشة جوه الباب'),
          ),
        ),
      );
}

class _Inside extends StatelessWidget {
  const _Inside();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('شاشة جوه الباب')),
        body: const Center(child: Text('ذكر')),
      );
}

void main() {
  testWidgets('الرجوع يتدرّج بالعكس: شاشة ← باب ← قسم ← الرئيسية',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  noorRoute<void>(const _Section()),
                ),
                child: const Text('الرئيسية'),
              ),
            ),
          ),
        ),
      ),
    );

    // رئيسية ← قسم ← باب ← شاشة جوه الباب
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('قسم'), findsOneWidget);

    await tester.tap(find.text('افتح الباب'));
    await tester.pumpAndSettle();
    expect(find.text('باب'), findsOneWidget);

    await tester.tap(find.text('افتح شاشة جوه الباب'));
    await tester.pumpAndSettle();
    expect(find.text('شاشة جوه الباب'), findsOneWidget);

    // الرجوع الأول: يرجع للباب مش للرئيسية.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('باب'), findsOneWidget);
    expect(find.text('شاشة جوه الباب'), findsNothing);

    // الرجوع التاني: لقسم.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('قسم'), findsOneWidget);
    expect(find.text('باب'), findsNothing);

    // الرجوع التالت: للرئيسية.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('قسم'), findsNothing);
  });
}
