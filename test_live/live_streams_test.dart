// فحص حقيقي لروابط القنوات والإذاعات (مش جزء من flutter test العادي):
//   flutter test test_live/live_streams_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/quran_channels.dart';
import 'package:noor_quran/data/radio_stations.dart';

const _ua = 'NoorQuran/1.0 (Android; +https://github.com/heshamghonim1978-bot/vq7-3mz-daw)';

Future<int> _status(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 25));
    request.headers.set(HttpHeaders.userAgentHeader, _ua);
    final response = await request.close().timeout(const Duration(seconds: 25));
    // نقرأ شوية بايتات عشان نتأكد إن فيه بث فعلًا.
    await response.take(1).drain<void>().timeout(const Duration(seconds: 20));
    return response.statusCode;
  } catch (error) {
    // ignore: avoid_print
    print('  فشل $url — $error');
    return -1;
  } finally {
    client.close(force: true);
  }
}

void main() {
  test('كل روابط القنوات بترد فعلًا', () async {
    for (final channel in kQuranChannels) {
      for (final url in channel.playUrls) {
        final code = await _status(url);
        // ignore: avoid_print
        print('${channel.name}: $code  $url');
        expect(code, anyOf(200, 206), reason: '${channel.name} $url');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('كل روابط الإذاعات بترد فعلًا', () async {
    for (final station in kRadioStations) {
      final code = await _status(station.url);
      // ignore: avoid_print
      print('${station.name}: $code');
      expect(code, anyOf(200, 206), reason: station.name);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
