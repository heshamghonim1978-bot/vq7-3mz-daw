import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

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

  double qiblaBearing() => _bearing(latitude, longitude);

  static double _bearing(double lat, double lon) => qiblaBearingFor(lat, lon);
}

/// بحث عن أقرب المساجد من OpenStreetMap عبر Overpass API.
/// البيانات © مساهمو OpenStreetMap، رخصة ODbL.
class MosqueService {
  MosqueService._();
  static final MosqueService instance = MosqueService._();

  static const attribution = '© مساهمو OpenStreetMap (ODbL)';

  Future<List<Mosque>> nearby({
    required double latitude,
    required double longitude,
    int radiusMeters = 2500,
    int limit = 25,
  }) async {
    final query = '''
[out:json][timeout:25];
(
  node(around:$radiusMeters,$latitude,$longitude)[amenity=place_of_worship][religion=muslim];
  way(around:$radiusMeters,$latitude,$longitude)[amenity=place_of_worship][religion=muslim];
);
out center $limit;
''';
    final uri = Uri.parse('https://overpass-api.de/api/interpreter');
    final response = await http
        .post(uri, body: {'data': query})
        .timeout(const Duration(seconds: 40));
    if (response.statusCode != 200) {
      throw Exception('خدمة الخرائط ردّت بحالة ${response.statusCode}');
    }
    return parse(response.body, latitude, longitude);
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

  static double _distance(double lat1, double lon1, double lat2, double lon2) =>
      distanceKm(lat1, lon1, lat2, lon2);
}

/// اتجاه القبلة لأي نقطة (درجات من الشمال).
double qiblaBearingFor(double latitude, double longitude) {
  const kaabaLat = 21.4225;
  const kaabaLng = 39.8262;
  final phiK = kaabaLat * math.pi / 180;
  final phi = latitude * math.pi / 180;
  final dLng = (kaabaLng - longitude) * math.pi / 180;
  final y = math.sin(dLng);
  final x = math.cos(phi) * math.tan(phiK) - math.sin(phi) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}
