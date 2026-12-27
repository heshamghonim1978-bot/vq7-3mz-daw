import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:noor_quran/data/mosque_service.dart';

const _sample = '''
{
  "version": 0.6,
  "elements": [
    {"type":"node","id":1,"lat":30.7870,"lon":31.0010,
     "tags":{"name:ar":"مسجد الدماطي","amenity":"place_of_worship","religion":"muslim"}},
    {"type":"way","id":2,"center":{"lat":30.7900,"lon":31.0050},
     "tags":{"name":"Al-Nour Mosque","amenity":"place_of_worship","religion":"muslim"}},
    {"type":"node","id":3,"lat":30.7866,"lon":31.0005,
     "tags":{"amenity":"place_of_worship","religion":"muslim"}}
  ]
}
''';

void main() {
  test('الاستعلام فيه نوع المكان والدين ونصف القطر', () {
    final q = MosqueService.buildQuery(
        latitude: 30.7865, longitude: 31.0004, radiusMeters: 2500, limit: 25);
    expect(q, contains('[amenity=place_of_worship]'));
    expect(q, contains('[religion=muslim]'));
    expect(q, contains('around:2500,30.7865,31.0004'));
    expect(q, contains('out center 25'));
  });

  test('الهيدرات فيها User-Agent وAccept صريحين', () {
    final h = MosqueService.requestHeaders;
    expect(h['User-Agent'], contains('NoorQuran'));
    expect(h['User-Agent']!.length, greaterThan(10));
    expect(h['Accept'], 'application/json');
    expect(h['Content-Type'], contains('x-www-form-urlencoded'));
  });

  test('الطلب بيتبعت POST والاستعلام في data= في الـbody', () async {
    late http.Request seen;
    final client = MockClient((request) async {
      seen = request;
      return http.Response(_sample, 200,
          headers: {'content-type': 'application/json'});
    });
    final mosques = await MosqueService.fetch(
      MosqueService.buildQuery(latitude: 30.7865, longitude: 31.0004),
      30.7865,
      31.0004,
      endpointList: const ['https://example.test/api/interpreter'],
      client: client,
    );
    expect(seen.method, 'POST');
    expect(seen.headers['User-Agent'], contains('NoorQuran'));
    expect(seen.bodyFields['data'], contains('[religion=muslim]'));
    expect(mosques, hasLength(3));
  });

  test('لو المرآة الأولى ردّت 406 بنجرّب اللي بعدها ونعرض نتايجها', () async {
    final calls = <String>[];
    final client = MockClient((request) async {
      calls.add(request.url.host);
      if (request.url.host == 'overpass-api.de') {
        return http.Response('Not Acceptable', 406);
      }
      return http.Response(_sample, 200,
          headers: {'content-type': 'application/json'});
    });
    final mosques = await MosqueService.fetch(
      MosqueService.buildQuery(latitude: 30.7865, longitude: 31.0004),
      30.7865,
      31.0004,
      endpointList: const [
        'https://overpass-api.de/api/interpreter',
        'https://overpass.kumi.systems/api/interpreter',
      ],
      client: client,
    );
    expect(calls, ['overpass-api.de', 'overpass.kumi.systems']);
    expect(mosques, hasLength(3));
  });

  test('لو كل المرايا فشلت الرسالة عربية ومفيهاش نص الاستثناء', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'overpass-api.de') {
        return http.Response('Not Acceptable', 406);
      }
      throw const SocketishException();
    });
    MosqueException? caught;
    try {
      await MosqueService.fetch(
        MosqueService.buildQuery(latitude: 30.7865, longitude: 31.0004),
        30.7865,
        31.0004,
        endpointList: const [
          'https://overpass-api.de/api/interpreter',
          'https://overpass.kumi.systems/api/interpreter',
        ],
        client: client,
      );
    } on MosqueException catch (error) {
      caught = error;
    }
    expect(caught, isNotNull);
    expect(caught!.failure, MosqueFailure.serviceUnavailable);
    expect(caught.message, 'الخدمة مش متاحة الآن');
    expect(caught.message, isNot(contains('Exception')));
    expect(caught.hint, isNot(contains('406')));
    expect(caught.cause.toString(), contains('406'));
  });

  test('التحليل بيرتّب بالمسافة وبياخد الاسم العربي الأول', () {
    final mosques = MosqueService.parse(_sample, 30.7865, 31.0004);
    expect(mosques.map((m) => m.name).toSet(),
        {'مسجد الدماطي', 'Al-Nour Mosque', 'مسجد بدون اسم مسجّل'});
    // الأقرب هو النقطة اللي على نفس الإحداثيات تقريبًا (بلا اسم مسجّل).
    expect(mosques.first.name, 'مسجد بدون اسم مسجّل');
    expect(mosques.first.distanceKm! < 0.1, isTrue);
    final distances = mosques.map((m) => m.distanceKm!).toList();
    final sorted = [...distances]..sort();
    expect(distances, sorted);
  });

  test('رد مش JSON بيتعامل كفشل خدمة مش crash', () async {
    final client = MockClient((request) async => http.Response('<html>', 200));
    await expectLater(
      MosqueService.fetch('x', 1, 1,
          endpointList: const ['https://a.test/api/interpreter'],
          client: client),
      throwsA(isA<MosqueException>()),
    );
  });
}

class SocketishException implements Exception {
  const SocketishException();
  @override
  String toString() => 'Exception: SocketException: Failed host lookup';
}
