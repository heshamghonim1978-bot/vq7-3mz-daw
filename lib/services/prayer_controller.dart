import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/prayer_times.dart';

/// مصدر واحد للموقع والمواقيت، تستخدمه الشاشة الرئيسية وشاشة المواقيت معًا.
class PrayerController extends ChangeNotifier {
  PrayerController._() {
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  static final PrayerController instance = PrayerController._();

  static const _fallbackLat = 30.0444;
  static const _fallbackLon = 31.2357;

  double latitude = _fallbackLat;
  double longitude = _fallbackLon;
  String locationLabel = 'القاهرة (موقع افتراضي)';
  bool usingFallback = true;
  bool loading = false;
  String? error;
  PrayerTimes? times;

  DateTime _now = DateTime.now();
  Timer? _clock;

  DateTime get now => _now;

  Future<void> ensureLoaded() async {
    if (times != null || loading) return;
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('خدمة الموقع مغلقة في الجهاز');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('لم يُسمح بالوصول إلى الموقع');
      }
      final position =
          await Geolocator.getCurrentPosition().timeout(const Duration(seconds: 25));
      latitude = position.latitude;
      longitude = position.longitude;
      usingFallback = false;
      locationLabel =
          'موقعك الحالي (${latitude.toStringAsFixed(2)}, ${longitude.toStringAsFixed(2)})';
    } catch (e) {
      error = '$e';
      latitude = _fallbackLat;
      longitude = _fallbackLon;
      usingFallback = true;
      locationLabel = 'القاهرة (موقع افتراضي)';
    }
    _compute();
    loading = false;
    notifyListeners();
  }

  void _compute() {
    times = PrayerTimes.compute(
      latitude: latitude,
      longitude: longitude,
      date: DateTime.now(),
    );
  }

  Prayer? get nextPrayer => times?.nextPrayer(_now);

  DateTime? get nextTime {
    final p = nextPrayer;
    if (p == null) return null;
    final t = times?[p];
    if (t == null) return null;
    return t.isAfter(_now) ? t : t.add(const Duration(days: 1));
  }

  /// نسبة ما مضى بين الصلاة السابقة والقادمة، لرسم حلقة العدّاد.
  double get progressToNext {
    final next = nextTime;
    if (next == null) return 0;
    final today = DateTime.now();
    final order = [
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ];
    DateTime? previous;
    for (final p in order) {
      final t = times?[p];
      if (t != null && t.isBefore(_now)) previous = t;
    }
    previous ??= DateTime(today.year, today.month, today.day, 0, 0);
    final total = next.difference(previous).inSeconds;
    if (total <= 0) return 0;
    final elapsed = _now.difference(previous).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  Duration get remainingToNext {
    final next = nextTime;
    if (next == null) return Duration.zero;
    final diff = next.difference(_now);
    return diff.isNegative ? Duration.zero : diff;
  }
}
