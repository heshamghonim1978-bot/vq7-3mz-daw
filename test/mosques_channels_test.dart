import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/mosque_service.dart';
import 'package:noor_quran/data/quran_channels.dart';

void main() {
  group('المساجد', () {
    test('تحليل رد Overpass: الأسماء والمسافات والترتيب', () {
      const body = '''
{"elements":[
 {"type":"node","lat":30.0500,"lon":31.2400,"tags":{"name":"مسجد النور"}},
 {"type":"node","lat":30.0460,"lon":31.2360,"tags":{"name:ar":"مسجد الرحمة"}},
 {"type":"way","center":{"lat":30.0700,"lon":31.2500},"tags":{"name":"جامع بعيد"}},
 {"type":"node","lat":30.0444,"lon":31.2357,"tags":{}}
]}''';
      final mosques = MosqueService.parse(body, 30.0444, 31.2357);
      expect(mosques.length, 4);
      expect(mosques.first.name, 'مسجد بدون اسم مسجّل');
      expect(mosques[1].name, 'مسجد الرحمة');
      expect(mosques.first.distanceKm! <= mosques.last.distanceKm!, isTrue);
      expect(mosques.every((m) => m.distanceKm != null), isTrue);
    });

    test('رد فاضي يرجّع قائمة فاضية بدون استثناء', () {
      expect(MosqueService.parse('{"elements":[]}', 30.0, 31.0), isEmpty);
    });

    test('رابط الخرائط يحتوي الإحداثيات', () {
      const mosque = Mosque(name: 'اختبار', latitude: 30.0444, longitude: 31.2357);
      final url = MosqueService.mapsUrl(mosque);
      expect(url, contains('30.044400'));
      expect(url, contains('31.235700'));
    });

    test('اتجاه القبلة من مسجد في القاهرة معقول', () {
      const mosque = Mosque(name: 'اختبار', latitude: 30.0444, longitude: 31.2357);
      expect(mosque.qiblaBearing(), closeTo(136.1, 1.0));
    });
  });

  group('قنوات القرآن', () {
    test('سبع قنوات بمعرّفات فريدة وروابط https', () {
      expect(kQuranChannels.length, 6);
      expect(kQuranChannels.map((c) => c.id).toSet().length,
          kQuranChannels.length);
      // ممنوع أي بث شيعي: قناة كربلاء (العتبة الحسينية) اتشالت
      for (final channel in kQuranChannels) {
        expect(channel.url.contains('ktvlive'), isFalse, reason: channel.name);
        expect(channel.url.contains('karbala'), isFalse, reason: channel.name);
      }
      for (final channel in kQuranChannels) {
        for (final url in channel.playUrls) {
          expect(url, startsWith('https://'), reason: channel.name);
        }
        expect(channel.name.trim(), isNotEmpty);
      }
    });

    test('قناة قطر: أربع جودات رسمية على أكاماي من غير مسار 20000612-b', () {
      final qatar = kQuranChannels.firstWhere((c) => c.id == 1);
      expect(qatar.playUrls.length, 4);
      for (final url in qatar.playUrls) {
        expect(url, startsWith('https://qatartv.akamaized.net/hls/live/20000612/'));
        expect(url.contains('20000612-b'), isFalse);
        expect(url, endsWith('.m3u8'));
      }
    });

    test('قناة القرآن المصرية المرئية اتشالت ومفيش رابط webvideocore', () {
      for (final channel in kQuranChannels) {
        for (final url in channel.playUrls) {
          expect(url.contains('webvideocore'), isFalse, reason: channel.name);
        }
      }
      expect(kQuranChannels.any((c) => c.name.contains('المصرية')), isFalse);
    });

    test('كل القنوات من دول عربية فقط', () {
      const arab = {
        'السعودية', 'البحرين', 'الإمارات', 'قطر', 'العراق', 'مصر', 'الكويت',
        'الأردن', 'عمان', 'المغرب', 'الجزائر', 'تونس', 'ليبيا', 'السودان',
        'اليمن', 'سوريا', 'لبنان', 'فلسطين', 'موريتانيا', 'الصومال', 'جيبوتي',
      };
      expect(kQuranChannels.every((c) => arab.contains(c.country)), isTrue);
    });
  });
}
