import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/design.dart';
import 'package:noor_quran/screens/home_screen.dart';
import 'package:noor_quran/services/prayer_controller.dart';
import 'package:noor_quran/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.load();
  });

  testWidgets('أعلى الرئيسية مكتوب فيه «نور القرآن» بدل التحية', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: RepaintBoundary(child: HomeScreen(onSelectTab: (_) {})),
    ));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('نور القرآن'), findsWidgets);
    expect(find.text('السلام عليكم'), findsNothing);

    final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first);
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      try {
        final dir = Directory('/workspace/shots');
        if (!dir.existsSync()) dir.createSync(recursive: true);
        File('${dir.path}/home_header.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      } catch (_) {}
    });

    // نترك التحديث الجاري يخلص قبل الإنهاء عشان ما يشتغلش على كائن مُفكَّك.
    await tester.pump(const Duration(seconds: 3));
    PrayerController.instance.dispose();
  });
}
