// اختبار شبكة حقيقي (مش جزء من flutter test العادي):
//   flutter test test_live/live_overpass_test.dart
// بيتأكد إن الطلب فعلًا بيرجّع مساجد من Overpass، مش بس إن الكود بيترجم.
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/mosque_service.dart';

void main() {
  test('طلب حقيقي: مساجد حول طنطا بترجع نتايج', () async {
    final result = await MosqueService.instance.nearby(
      latitude: 30.7865,
      longitude: 31.0004,
      radiusMeters: 2500,
    );
    // ignore: avoid_print
    print('عدد المساجد: ${result.mosques.length} (من كاش: ${result.fromCache})');
    for (final m in result.mosques.take(6)) {
      // ignore: avoid_print
      print('${m.name} — ${m.distanceKm!.toStringAsFixed(2)} كم');
    }
    expect(result.fromCache, isFalse);
    expect(result.mosques, isNotEmpty);
    expect(result.mosques.first.distanceKm, isNotNull);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
