import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/main.dart';
import 'package:noor_quran/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.load();
  });

  testWidgets('شاشة الإقلاع تظهر نصًا واضحًا ولا تكون فارغة', (tester) async {
    bootReady.value = false;
    await tester.pumpWidget(const NoorApp());
    await tester.pump();
    expect(find.text('جارٍ تجهيز التطبيق…'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
