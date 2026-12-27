import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'prayer_times.dart';

class Mosque {
  const Mosque({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.distanceKm,
  });

  final String name;
  final double latitude;
  final double longitude;
  final double? distanceKm;

  double qiblaBearing() => qiblaBearingFor(latitude, longitude);

  Map<String, dynamic> toJson() => {
        'name': name,
        'lat': latitude,
        'lon': longitude,
        'distance': distanceKm,
      };

  static Mosque fromJson(Map<String, dynamic> json) => Mosque(
        name: (json['name'] ?? '').toString(),
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lon'] as num).toDouble(),
        distanceKm: (json['distance'] as num?)?.toDouble(),
      );
}

class MosquesResult {
  const MosquesResult({
    required this.mosques,
    required this.fromCache,
    this.cachedAt,
  });

  final List<Mosque> mosques;
  final bool fromCache;
  final DateTime? cachedAt;
}

/// سبب فشل جلب المساجد كما يظهر للمستخدم.
enum MosqueFailure {
  /// الخدمة نفسها مش متاحة أو كل المرايا فشلت.
  serviceUnavailable,

  /// مفيش إذن موقع، فمفيش إحداثيات نبحث بيها.
  noLocation,
}

/// فشل جلب المساجد. الرسالة عربية جاهزة للعرض، والسبب التقني في اللوج بس.
class MosqueException implements Exception {
  const MosqueException(this.failure, [this.cause]);

  final MosqueFailure failure;

  /// السبب التقني (حالة HTTP أو نص الاستثناء) — للسجل فقط، مش للعرض.
  final Object? cause;

  String get message => switch (failure) {
        MosqueFailure.serviceUnavailable => 'الخدمة مش متاحة الآن',
        MosqueFailure.noLocation => 'محتاجين موقعك الأول عشان ندوّر على المساجد',
      };

  String get hint => switch (failure) {
        MosqueFailure.serviceUnavailable =>
          'خدمة خرائط OpenStreetMap مش بترد دلوقتي. جرّب تاني بعد شوية.',
        MosqueFailure.noLocation =>
          'فعّل إذن الموقع أو اختار مدينتك من شاشة المواقيت، وبعدها ارجع هنا.',
      };

  @override
  String toString() => 'MosqueException($failure${cause == null ? '' : ': $cause'})';
}

/// بحث عن أقرب المساجد من OpenStreetMap عبر Overpass API.
/// البيانات © مساهمو OpenStreetMap، رخصة ODbL.
/// آخر نتيجة ناجحة تُحفظ وتُعرض بدون إنترنت مع تنبيه إنها محفوظة.
class MosqueService {
  MosqueService._();
  static final MosqueService instance = MosqueService._();

  static const attribution = '© مساهمو OpenStreetMap (ODbL)';

  /// مرايا Overpass بالترتيب: الرسمي أولًا، وبعده مرايا بديلة.
  /// بعض المرايا بترفض الطلب بحالة 406 أو 429، فبنجرّب اللي بعدها.
  static const endpoints = <String>[
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
  ];

  static const userAgent =
      'NoorQuran/1.0 (Android; +https://github.com/heshamghonim1978-bot/vq7-3mz-daw)';

  /// هيدرات الطلب: Overpass بيرفض (406) الطلبات اللي من غير User-Agent واضح.
  static Map<String, String> get requestHeaders => const {
        'User-Agent': userAgent,
        'Accept': 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded; charset=utf-8',
      };

  /// استعلام Overpass لمساجد حول نقطة (منفصل ليكون قابلًا للاختبار).
  static String buildQuery({
    required double latitude,
    required double longitude,
    int radiusMeters = 2500,
    int limit = 25,
  }) =>
      '[out:json][timeout:25];'
      '('
      'node(around:$radiusMeters,$latitude,$longitude)'
      '[amenity=place_of_worship][religion=muslim];'
      'way(around:$radiusMeters,$latitude,$longitude)'
      '[amenity=place_of_worship][religion=muslim];'
      ');'
      'out center $limit;';

  Future<File> _cacheFile() async {
    final base = await getApplicationSupportDirectory();
    return File('${base.path}/mosques_cache.json');
  }

  Future<MosquesResult> nearby({
    required double latitude,
    required double longitude,
    int radiusMeters = 2500,
    int limit = 25,
  }) async {
    final query = buildQuery(
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      limit: limit,
    );
    try {
      final mosques = await fetch(query, latitude, longitude);
      await _saveCache(mosques);
      return MosquesResult(mosques: mosques, fromCache: false);
    } on MosqueException catch (error) {
      final cached = await _readCache();
      if (cached != null && cached.mosques.isNotEmpty) {
        return cached;
      }
      throw MosqueException(error.failure, error.cause);
    }
  }

  /// يجرّب المرايا بالترتيب ويرجّع أول نتيجة تُقرأ صح.
  /// الاستعلام بيتبعت في الـbody باسم data= عبر POST، زي ما Overpass بيطلب.
  static Future<List<Mosque>> fetch(
    String query,
    double fromLat,
    double fromLon, {
    List<String>? endpointList,
    http.Client? client,
  }) async {
    final owned = client == null ? http.Client() : null;
    final httpClient = client ?? owned!;
    final reasons = <String>[];
    try {
      for (final endpoint in endpointList ?? endpoints) {
        try {
          final response = await httpClient
              .post(
                Uri.parse(endpoint),
                headers: requestHeaders,
                body: {'data': query},
              )
              .timeout(const Duration(seconds: 25));
          if (response.statusCode != 200) {
            reasons.add('HTTP ${response.statusCode} من $endpoint');
            debugPrint('mosques: ${reasons.last}');
            continue;
          }
          final mosques = parse(response.body, fromLat, fromLon);
          debugPrint('mosques: $endpoint رجّع ${mosques.length} مسجد');
          return mosques;
        } catch (error) {
          reasons.add('$endpoint: $error');
          debugPrint('mosques: $endpoint فشل — $error');
        }
      }
    } finally {
      owned?.close();
    }
    throw MosqueException(
        MosqueFailure.serviceUnavailable, reasons.join(' | '));
  }

  Future<void> _saveCache(List<Mosque> mosques) async {
    try {
      final file = await _cacheFile();
      await file.writeAsString(jsonEncode({
        'savedAt': DateTime.now().toIso8601String(),
        'mosques': mosques.map((m) => m.toJson()).toList(),
      }));
    } catch (_) {
      // فشل التخزين لا يمنع عرض النتائج.
    }
  }

  Future<MosquesResult?> _readCache() async {
    try {
      final file = await _cacheFile();
      if (!await file.exists()) return null;
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final list = (data['mosques'] as List).cast<Map<String, dynamic>>();
      return MosquesResult(
        mosques: list.map(Mosque.fromJson).toList(growable: false),
        fromCache: true,
        cachedAt: DateTime.tryParse((data['savedAt'] ?? '').toString()),
      );
    } catch (_) {
      return null;
    }
  }

  /// تحليل رد Overpass (منفصل عن الشبكة ليكون قابلًا للاختبار).
  static List<Mosque> parse(String body, double fromLat, double fromLon) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final elements = (data['elements'] as List?) ?? const [];
    final mosques = <Mosque>[];
    for (final raw in elements) {
      if (raw is! Map<String, dynamic>) continue;
      final tags = (raw['tags'] as Map<String, dynamic>?) ?? const {};
      final name = (tags['name:ar'] ?? tags['name'] ?? '').toString().trim();
      final lat = (raw['lat'] as num?)?.toDouble() ??
          ((raw['center'] as Map<String, dynamic>?)?['lat'] as num?)?.toDouble();
      final lon = (raw['lon'] as num?)?.toDouble() ??
          ((raw['center'] as Map<String, dynamic>?)?['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) continue;
      mosques.add(Mosque(
        name: name.isEmpty ? 'مسجد بدون اسم مسجّل' : name,
        latitude: lat,
        longitude: lon,
        distanceKm: distanceKm(fromLat, fromLon, lat, lon),
      ));
    }
    mosques.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
    return mosques;
  }

  /// رابط فتح المسجد في خرائط الجهاز.
  static String mapsUrl(Mosque mosque) {
    final lat = mosque.latitude.toStringAsFixed(6);
    final lon = mosque.longitude.toStringAsFixed(6);
    return 'https://www.google.com/maps/search/?api=1&query=$lat,$lon';
  }
}

/// اتجاه القبلة لأي نقطة (درجات من الشمال).
double qiblaBearingFor(double latitude, double longitude) {
  const kaabaLat = 21.4225;
  const kaabaLng = 39.8262;
  const phiK = kaabaLat * math.pi / 180;
  final phi = latitude * math.pi / 180;
  final dLng = (kaabaLng - longitude) * math.pi / 180;
  final y = math.sin(dLng);
  final x = math.cos(phi) * math.tan(phiK) - math.sin(phi) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}
