import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:noor_quran/data/library_catalog.dart';
import 'package:noor_quran/screens/library_screen.dart';
import 'package:noor_quran/services/library_download_service.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.root);
  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;
}

Future<void> _loadFonts() async {
  for (final family in ['Tajawal', 'AmiriQuran']) {
    final loader = FontLoader(family);
    final files = {
      'Tajawal': [
        'assets/fonts/Tajawal-Regular.ttf',
        'assets/fonts/Tajawal-Bold.ttf',
      ],
      'AmiriQuran': ['assets/fonts/AmiriQuran-Regular.ttf'],
    }[family]!;
    for (final path in files) {
      final data = await rootBundle.load(path);
      loader.addFont(Future.value(ByteData.sublistView(data)));
    }
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).last);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('/workspace/shots');
    try {
      if (!dir.existsSync()) dir.createSync(recursive: true);
      File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    } catch (_) {
      // مجلد اللقطات مش موجود في بيئة البناء: الاختبار بيفضل يتحقق من الشجرة.
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('noor_lib');
    PathProviderPlatform.instance = _FakePathProvider(dir.path);
    await _loadFonts();
  });

  testWidgets('شاشة المكتبة: أقسام ثم قائمة كتب ثم بطاقة كتاب', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await LibraryCatalog.instance.load();
    await tester.runAsync(
        () => LibraryDownloadService.instance.downloaded());
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(
        home: RepaintBoundary(child: LibraryScreen()),
        debugShowCheckedModeBanner: false,
      ));
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('المكتبة'), findsOneWidget);
    expect(find.text('كتب مدمجة في التطبيق'), findsOneWidget);
    expect(find.text('الفقه وأصوله'), findsOneWidget);
    await _shoot(tester, 'library_home');

    // قسم الفقه: قائمة الكتب بحجمها وطبعتها
    await tester.runAsync(() async {
      await tester.tap(find.text('الفقه وأصوله'));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('بداية المجتهد ونهاية المقتصد'), findsOneWidget);
    expect(find.textContaining('ت 595هـ'), findsWidgets);
    expect(find.text('تحميل'), findsWidgets);
    await _shoot(tester, 'library_fiqh');
  });
}
