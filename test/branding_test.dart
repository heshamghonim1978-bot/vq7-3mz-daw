import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('شعار التطبيق موجود كملف ويُحمَّل من الأصول', () async {
    final file = File('assets/branding/logo.jpg');
    expect(file.existsSync(), isTrue, reason: 'ملف الشعار مفقود');
    final bytes = await rootBundle.load('assets/branding/logo.jpg');
    expect(bytes.lengthInBytes, greaterThan(100000));
  });

  test('أيقونات المشغّل بكل الكثافات موجودة (تقليدي + دائري + طبقة تكيفية)', () {
    const densities = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    densities.forEach((density, legacySize) {
      final base = 'android_overrides/res/mipmap-$density';
      expect(File('$base/ic_launcher.png').existsSync(), isTrue,
          reason: 'ic_launcher مفقود في $density');
      expect(File('$base/ic_launcher_round.png').existsSync(), isTrue,
          reason: 'ic_launcher_round مفقود في $density');
      expect(File('$base/ic_launcher_foreground.png').existsSync(), isTrue,
          reason: 'الطبقة التكيفية مفقودة في $density');
    });

    for (final name in ['ic_launcher.xml', 'ic_launcher_round.xml']) {
      final f = File('android_overrides/res/mipmap-anydpi-v26/$name');
      expect(f.existsSync(), isTrue, reason: '$name مفقود');
      final xml = f.readAsStringSync();
      expect(xml.contains('adaptive-icon'), isTrue);
      expect(xml.contains('@mipmap/ic_launcher_foreground'), isTrue);
      expect(xml.contains('@color/ic_launcher_background'), isTrue);
    }
  });

  test('شاشة البداية تستخدم صورة الشعار كما هي', () {
    final xml =
        File('android_overrides/res/drawable/launch_background.xml').readAsStringSync();
    expect(xml.contains('@drawable/logo'), isTrue);
    expect(
        File('android_overrides/res/drawable-nodpi/logo.png').existsSync(), isTrue);
    final colors =
        File('android_overrides/res/values/colors.xml').readAsStringSync();
    expect(colors.contains('splash_background'), isTrue);
  });
}
