import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/design.dart';
import 'package:noor_quran/services/prayer_controller.dart' show LocationIssue, locationIssueText;
import 'package:noor_quran/widgets/location_issue_card.dart';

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

  Future<void> pumpCard(WidgetTester tester, LocationIssue issue) async {
    await tester.binding.setSurfaceSize(const Size(390, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: RepaintBoundary(
        child: Scaffold(
          body: Center(
            child: LocationIssueCard(
              issue: issue,
              message: locationIssueText(issue),
              loading: false,
              isDark: false,
              onPrimary: () {},
              onPickCity: () {},
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('بطاقة الموقع: نص وزر مختلف لكل حالة', (tester) async {
    const cases = [
      (LocationIssue.serviceDisabled, 'location_service_off', 'إعدادات الموقع',
          'إعدادات الموقع'),
      (LocationIssue.permissionDenied, 'location_permission_denied',
          'استخدم موقعي', 'استخدم موقعي'),
      (LocationIssue.permissionDeniedForever, 'location_permission_forever',
          'إعدادات التطبيق', 'إعدادات التطبيق'),
      (LocationIssue.lookupFailed, 'location_lookup_failed', 'جرّب تاني',
          'تعذّر تحديد موقعك'),
    ];

    for (final (issue, name, button, messagePart) in cases) {
      await pumpCard(tester, issue);
      expect(find.text(button), findsOneWidget, reason: 'زر الحالة $issue');
      expect(find.textContaining(messagePart), findsWidgets,
          reason: 'نص الحالة $issue');
      await _shoot(tester, name);
    }
  });

  testWidgets('زر «اختار مدينتي» موجود في كل الحالات', (tester) async {
    for (final issue in [
      LocationIssue.serviceDisabled,
      LocationIssue.permissionDenied,
      LocationIssue.permissionDeniedForever,
      LocationIssue.lookupFailed,
    ]) {
      await pumpCard(tester, issue);
      expect(find.text('اختار مدينتي'), findsOneWidget, reason: '$issue');
    }
  });
}
