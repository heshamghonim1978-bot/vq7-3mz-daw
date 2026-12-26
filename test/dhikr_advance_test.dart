import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/adhkar_repository.dart';
import 'package:noor_quran/screens/adhkar_screen.dart';

DhikrChapter _chapter() => const DhikrChapter(
      id: 5000,
      title: 'باب تجريبي',
      section: DhikrSection.athkar,
      items: [
        Dhikr(text: 'ذكر أول', repeat: 2, reference: ''),
        Dhikr(text: 'ذكر ثانٍ', repeat: 1, reference: ''),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('العدّاد بينقص، وبيتنقل للذكر اللي بعده، وبيقف عند الآخر',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
        MaterialApp(home: DhikrChapterScreen(chapter: _chapter())));
    await tester.pumpAndSettle();

    expect(find.text('عدّ (2)'), findsOneWidget);
    await tester.tap(find.text('عدّ (2)'));
    await tester.pumpAndSettle();
    expect(find.text('عدّ (1)'), findsOneWidget);

    // آخر ضغطة على الذكر الأول: يخلص وينتقل للثاني (زرار «أعد» يظهر)
    await tester.tap(find.text('عدّ (1)'));
    await tester.pumpAndSettle();
    expect(find.text('أعد'), findsOneWidget);

    // الذكر الثاني مرة واحدة: زراره «تم»، وبعدها الباب يقف من غير ما يلفّ
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('أعد'), findsNWidgets(2));
  });
}
