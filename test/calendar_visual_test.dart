import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/screens/calendar_screen.dart';

Future<void> _loadFonts() async {
  for (final path in [
    'assets/fonts/Tajawal-Regular.ttf',
    'assets/fonts/Tajawal-Bold.ttf',
  ]) {
    final loader = FontLoader('Tajawal');
    loader.addFont(rootBundle.load(path));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('التقويم: الخلية فيها الهجري والميلادي واليوم', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(const MaterialApp(
      home: RepaintBoundary(child: CalendarScreen()),
      debugShowCheckedModeBanner: false,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('اليوم:'), findsOneWidget);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first);
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      // اللقطة للتفتيش المحلي فقط: في بيئة البناء المسار مش متاح، والاختبار
      // بيفضل يتحقق من الشجرة من غير ما يفشل.
      try {
        final dir = Directory('/workspace/shots');
        if (!dir.existsSync()) dir.createSync(recursive: true);
        File('${dir.path}/calendar.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      } catch (_) {}
    });
  });
}
