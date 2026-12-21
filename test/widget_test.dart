import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/quran_repository.dart';
import 'package:noor_quran/main.dart';
import 'package:noor_quran/screens/quran_screen.dart';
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

  testWidgets('شاشة المصحف تُبنى بدون استثناء', (tester) async {
    await QuranRepository.instance.load();
    await tester.pumpWidget(const MaterialApp(home: QuranScreen()));
    await tester.pump();
    final error = tester.takeException();
    expect(error, isNull, reason: 'استثناء أثناء بناء شاشة المصحف: $error');
    expect(find.byType(TextField), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
