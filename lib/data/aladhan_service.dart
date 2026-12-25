import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'prayer_times.dart';

/// مواقيت الصلاة من واجهة AlAdhan بالطريقة المصرية (method=5)،
/// مع تخزين شهري محلي عشان تشتغل بدون إنترنت بعد أول تحميل.
class AladhanService {
  AladhanService._();
  static final AladhanService instance = AladhanService._();

  static const int egyptianMethod = 5;

  final Map<String, Map<DateTime, Map<Prayer, DateTime>>> _memory = {};

  String _cacheKey(DateTime month, double lat, double lon) =>
      'aladhan_${month.year}_${month.month}_${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}';

  static String monthUrl(DateTime month, double lat, double lon) =>
      'https://api.aladhan.com/v1/calendar/${month.year}/${month.month}'
      '?latitude=${lat.toStringAsFixed(4)}&longitude=${lon.toStringAsFixed(4)}'
      '&method=$egyptianMethod&school=0';

  /// يحمّل الشهر كامل (أو يقرأه من الكاش). يرجع خريطة: يوم → مواقيت.
  Future<Map<DateTime, Map<Prayer, DateTime>>> loadMonth({
    required DateTime month,
    required double latitude,
    required double longitude,
    bool forceRefresh = false,
  }) async {
    final first = DateTime(month.year, month.month, 1);
    final key = _cacheKey(first, latitude, longitude);
    if (!forceRefresh && _memory.containsKey(key)) return _memory[key]!;

    if (!forceRefresh) {
      final cached = await _readCache(key);
      if (cached != null && cached.isNotEmpty) {
        _memory[key] = cached;
        return cached;
      }
    }

    try {
      final response = await http
          .get(Uri.parse(monthUrl(first, latitude, longitude)))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final parsed = _parseMonth(decoded);
        if (parsed.isNotEmpty) {
          _memory[key] = parsed;
          await _writeCache(key, parsed);
          return parsed;
        }
      }
    } catch (_) {
      // الشبكة وقعت أو الرد غير متوقع — نكمّل بالكاش أو بالحساب المحلي.
    }

    final cached = await _readCache(key);
    if (cached != null && cached.isNotEmpty) {
      _memory[key] = cached;
      return cached;
    }
    return const {};
  }

  /// مواقيت يوم واحد، أو null لو مش متاحة (وقتها الشاشة تحسب محليًا).
  Future<Map<Prayer, DateTime>?> timesFor({
    required DateTime day,
    required double latitude,
    required double longitude,
    bool forceRefresh = false,
  }) async {
    final month = await loadMonth(
      month: DateTime(day.year, day.month, 1),
      latitude: latitude,
      longitude: longitude,
      forceRefresh: forceRefresh,
    );
    return month[DateTime(day.year, day.month, day.day)];
  }

  Map<DateTime, Map<Prayer, DateTime>> _parseMonth(Map<String, dynamic> body) {
    final out = <DateTime, Map<Prayer, DateTime>>{};
    final data = body['data'];
    if (data is! List) return out;
    for (final entry in data) {
      if (entry is! Map) continue;
      final timings = entry['timings'];
      final date = entry['date'];
      if (timings is! Map || date is! Map) continue;
      final gregorian = date['gregorian'];
      if (gregorian is! Map) continue;
      final dateText = gregorian['date'] as String?; // DD-MM-YYYY
      final parts = dateText?.split('-');
      if (parts == null || parts.length != 3) continue;
      final d = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (d == null || m == null || y == null) continue;
      final day = DateTime(y, m, d);

      final map = <Prayer, DateTime>{};
      void put(Prayer prayer, String key) {
        final raw = timings[key];
        if (raw is! String) return;
        final time = _parseClock(raw);
        if (time == null) return;
        map[prayer] = DateTime(y, m, d, time.$1, time.$2);
      }

      put(Prayer.fajr, 'Fajr');
      put(Prayer.sunrise, 'Sunrise');
      put(Prayer.dhuhr, 'Dhuhr');
      put(Prayer.asr, 'Asr');
      put(Prayer.maghrib, 'Maghrib');
      put(Prayer.isha, 'Isha');
      if (map.isNotEmpty) out[day] = map;
    }
    return out;
  }

  /// "05:12 (EET)" أو "05:12" → (5, 12)
  (int, int)? _parseClock(String raw) {
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw);
    if (match == null) return null;
    final h = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    if (h == null || m == null || h > 23 || m > 59) return null;
    return (h, m);
  }

  Future<Map<DateTime, Map<Prayer, DateTime>>?> _readCache(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final out = <DateTime, Map<Prayer, DateTime>>{};
      decoded.forEach((dayKey, value) {
        final parts = dayKey.split('-');
        if (parts.length != 3) return;
        final day = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
        final map = <Prayer, DateTime>{};
        (value as Map<String, dynamic>).forEach((name, minutes) {
          final prayer = _byName(name);
          if (prayer == null) return;
          final total = (minutes as num).toInt();
          map[prayer] = DateTime(day.year, day.month, day.day, total ~/ 60, total % 60);
        });
        if (map.isNotEmpty) out[day] = map;
      });
      return out;
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String key, Map<DateTime, Map<Prayer, DateTime>> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = <String, Map<String, int>>{};
      data.forEach((day, times) {
        final dayKey = '${day.year}-${day.month}-${day.day}';
        encoded[dayKey] = {
          for (final entry in times.entries)
            entry.key.name: entry.value.hour * 60 + entry.value.minute,
        };
      });
      await prefs.setString(key, jsonEncode(encoded));
    } catch (_) {
      // الكاش رفاهية — لو فشل نكمل عادي.
    }
  }

  Prayer? _byName(String name) {
    for (final prayer in Prayer.values) {
      if (prayer.name == name) return prayer;
    }
    return null;
  }
}
