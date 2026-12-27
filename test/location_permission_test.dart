import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:noor_quran/services/prayer_controller.dart';

void main() {
  test('خدمة الموقع مقفولة: الحالة تظهر كخدمة لا كإذن', () {
    expect(
      decideLocationIssue(
        serviceEnabled: false,
        permission: LocationPermission.whileInUse,
      ),
      LocationIssue.serviceDisabled,
    );
  });

  test('الإذن مرفوض مرة يُطلب تاني، والمرفوض نهائيًا يفتح الإعدادات', () {
    expect(
      decideLocationIssue(
        serviceEnabled: true,
        permission: LocationPermission.denied,
      ),
      LocationIssue.permissionDenied,
    );
    expect(
      decideLocationIssue(
        serviceEnabled: true,
        permission: LocationPermission.deniedForever,
      ),
      LocationIssue.permissionDeniedForever,
    );
  });

  test('الإذن المقبول (أثناء الاستخدام أو دائمًا) يعني مفيش مشكلة', () {
    for (final permission in [
      LocationPermission.whileInUse,
      LocationPermission.always,
    ]) {
      expect(
        decideLocationIssue(serviceEnabled: true, permission: permission),
        LocationIssue.none,
        reason: '$permission',
      );
    }
  });

  test('لكل حالة نص مختلف عن التانية', () {
    final texts = {
      for (final issue in [
        LocationIssue.serviceDisabled,
        LocationIssue.permissionDenied,
        LocationIssue.permissionDeniedForever,
        LocationIssue.lookupFailed,
      ])
        issue: locationIssueText(issue),
    };
    expect(texts.values.toSet().length, texts.length,
        reason: 'النصوص لازم تفرّق بين الحالات');
    expect(texts[LocationIssue.serviceDisabled], contains('إعدادات الموقع'));
    expect(texts[LocationIssue.permissionDeniedForever],
        contains('إعدادات التطبيق'));
    expect(texts[LocationIssue.permissionDenied], contains('استخدم موقعي'));
  });
}
