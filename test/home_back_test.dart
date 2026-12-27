import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/nav.dart';

/// شل مصغّر: تبويبان، الرئيسية والأذكار، بنفس سلوك SectionRootBack.
class _Harness extends StatefulWidget {
  const _Harness();
  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return SectionRootBack(
      atHome: index == 0,
      onBackToHome: () => setState(() => index = 0),
      child: Scaffold(
        body: Center(child: Text(index == 0 ? 'الرئيسية' : 'الأذكار')),
        bottomNavigationBar: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton(
              onPressed: () => setState(() => index = 0),
              child: const Text('الرئيسية'),
            ),
            TextButton(
              onPressed: () => setState(() => index = 1),
              child: const Text('الأذكار'),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  testWidgets('الرجوع من جذر قسم يرجع للرئيسية ولا يقفل التطبيق',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _Harness()));
    await tester.tap(find.text('الأذكار'));
    await tester.pumpAndSettle();
    expect(find.text('الأذكار'), findsWidgets);

    final popped = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // الرجوع اتعامل معاه داخل التطبيق، فالمسار ما اتقفلش.
    expect(popped, isTrue);
    expect(find.text('الرئيسية'), findsWidgets);
  });

  testWidgets('الرجوع من الرئيسية مسموح (بيقفل التطبيق)', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _Harness()));
    final scopes = find.byWidgetPredicate((w) => w is PopScope);
    expect(scopes, findsWidgets, reason: 'SectionRootBack لازم يبني PopScope');
    expect(tester.widgetList<PopScope>(scopes).first.canPop, isTrue);
  });
}
