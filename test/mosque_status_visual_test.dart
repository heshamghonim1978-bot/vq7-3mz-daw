import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/design.dart';
import 'package:noor_quran/data/mosque_service.dart';
import 'package:noor_quran/widgets/mosque_status_view.dart';

Future<void> _loadFonts() async {
  for (final path in [
    'assets/fonts/Tajawal-Regular.ttf',
    'assets/fonts/Tajawal-Medium.ttf',
    'assets/fonts/Tajawal-Bold.ttf',
  ]) {
    final loader = FontLoader('Tajawal');
    loader.addFont(rootBundle.load(path));
    await loader.load();
  }
  final icons = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    try {
      final dir = Directory('/workspace/shots');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    } catch (_) {}
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('رسالة «الخدمة مش متاحة الآن» من غير أي نص تقني',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: RepaintBoundary(
        child: Scaffold(
          appBar: AppBar(title: const Text('المساجد المجاورة')),
          body: MosqueStatusView(
            isDark: false,
            icon: Icons.cloud_off,
            title: 'الخدمة مش متاحة الآن',
            body: 'خدمة الخرائط مش بترد دلوقتي. جرّب تاني بعد شوية.',
            onAction: () {},
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('الخدمة مش متاحة الآن'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.textContaining('406'), findsNothing);
    await _shoot(tester, 'mosques_service_down');
  });

  testWidgets('نص الفشل اللي بيوصل للمستخدم عربي ومفهوم', (tester) async {
    const failure = MosqueException(MosqueFailure.serviceUnavailable,
        'HTTP 406 من https://overpass-api.de/api/interpreter');
    expect(failure.message, 'الخدمة مش متاحة الآن');
    expect(failure.message, isNot(contains('406')));
    expect(failure.message, isNot(contains('HTTP')));
    expect(failure.hint, contains('جرّب تاني'));
    // السبب التقني محفوظ للسجل.
    expect(failure.cause.toString(), contains('406'));
  });
}
