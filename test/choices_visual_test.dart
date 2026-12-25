import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/widgets/choice_dropdown.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
  }.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final data = await rootBundle.load(path);
      loader.addFont(Future.value(ByteData.sublistView(data)));
    }
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('/workspace/shots');
    try {
      if (!dir.existsSync()) dir.createSync(recursive: true);
      File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    } catch (_) {
      // مش مهم في بيئة البناء.
    }
  });
}

Widget _harness() {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: SafeArea(
        child: RepaintBoundary(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('الحفظ والمراجعة',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceDropdown<int>(
                        label: 'التكرار',
                        value: 7,
                        items: const [1, 2, 3, 5, 7, 10],
                        onChanged: (_) {},
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceDropdown<int>(
                        label: 'الوقفة (ثانية)',
                        value: 3,
                        items: const [0, 1, 2, 3, 5],
                        onChanged: (_) {},
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceDropdown<double>(
                        label: 'السرعة',
                        value: 1.0,
                        items: const [0.75, 1.0, 1.25],
                        valueLabel: (value) => '${value}x',
                        onChanged: (_) {},
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceDropdown<String>(
                        label: 'الذكر',
                        value: 'سبحان الله وبحمده',
                        items: const [
                          'سبحان الله',
                          'سبحان الله وبحمده',
                          'لا إله إلا الله',
                        ],
                        onChanged: (_) {},
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceDropdown<int>(
                        label: 'الهدف',
                        value: 33,
                        items: const [33, 100, 1000],
                        onChanged: (_) {},
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  testWidgets('الحقول المنسدلة: القيمة المختارة ظاهرة وهي مقفولة',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 400));
    await tester.pumpWidget(_harness());
    await tester.pumpAndSettle();

    expect(find.text('التكرار'), findsOneWidget);
    expect(find.text('الوقفة (ثانية)'), findsOneWidget);
    expect(find.text('السرعة'), findsOneWidget);
    // القيمة المختارة ظاهرة في الحقل المقفول
    expect(find.text('7'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('1.0x'), findsOneWidget);
    expect(find.text('سبحان الله وبحمده'), findsOneWidget);
    expect(find.text('33'), findsOneWidget);
    await _shoot(tester, 'choices_row');
  });

  testWidgets('الضغط بيفتح قائمة الاختيارات ويختار', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 400));
    int? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 200,
            child: ChoiceDropdown<int>(
              label: 'التكرار',
              value: 3,
              items: const [1, 2, 3, 5, 7, 10],
              onChanged: (value) => picked = value,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    // القائمة مفتوحة وفيها الاختيارات كلها
    expect(find.text('10'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();
    expect(picked, 10);
  });
}
