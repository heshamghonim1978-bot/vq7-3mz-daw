import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/aladhan_service.dart';
import '../data/cities.dart';
import '../data/notification_plan.dart';
import '../data/prayer_times.dart';
import 'notification_service.dart';
import 'settings.dart';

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

  /// مصدر المواقيت الحالي: من AlAdhan أو حساب محلي.
  String timesSource = 'حساب محلي';

  PrayerTimes? times;

  DateTime _now = DateTime.now();
  Timer? _clock;

  DateTime get now => _now;

  Future<void> ensureLoaded() async {
    if (times != null || loading) return;
    // بنقرأ الموقع من غير ما نسأل عن الإذن؛ الطلب بيحصل لما المستخدم يضغط
    // «استخدم موقعي» في شاشة المواقيت، بعد ما يشوف السبب.
    await refresh(askPermission: false);
  }

  /// المدينة المختارة يدويًا، أو null لو بنستخدم موقع الجهاز.
  String? manualCityName;

  /// محتاج يختار مدينة (الموقع مرفوض أو فشل).
  bool needCityChoice = false;

  StreamSubscription<Position>? _positionWatch;

  /// يختار مدينة يدويًا ويحفظها، والاختيار بيفضل لحد ما يغيّره.
  Future<void> useCity(AppCity city) async {
    manualCityName = city.name;
    await Settings.instance.setManualCity(city.name);
    await _positionWatch?.cancel();
    _positionWatch = null;
    latitude = city.latitude;
    longitude = city.longitude;
    usingFallback = false;
    needCityChoice = false;
    error = null;
    locationLabel = city.label;
    loading = true;
    notifyListeners();
    await _loadTimes();
    loading = false;
    notifyListeners();
    unawaited(rescheduleNotifications());
  }

  /// يرجع لموقع الجهاز (ويطلب الإذن لو لزم).
  Future<void> useDeviceLocation() async {
    await Settings.instance.setManualCity(null);
    manualCityName = null;
    await refresh(askPermission: true);
  }

  /// أقرب مدينة معروفة للموقع الحالي، لعرض اسم بدل الإحداثيات.
  AppCity? nearestCity(double lat, double lon) {
    AppCity? best;
    var bestDistance = double.infinity;
    for (final city in kCities) {
      final d = _distanceKm(lat, lon, city.latitude, city.longitude);
      if (d < bestDistance) {
        bestDistance = d;
        best = city;
      }
    }
    return bestDistance <= 60 ? best : null;
  }

  static double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    const rad = 3.141592653589793 / 180;
    final dLat = (lat2 - lat1) * rad;
    final dLon = (lon2 - lon1) * rad;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1 * rad) *
            math.cos(lat2 * rad) *
            math.pow(math.sin(dLon / 2), 2);
    return r * 2 * math.atan2(math.sqrt(a.toDouble()), math.sqrt(1 - a.toDouble()));
  }

  static double _cos(double x) => math.cos(x);
  static double _sqrt(double x) => math.sqrt(x);
  static double _atan2(double y, double x) => math.atan2(y, x);

  Future<void> refresh({bool askPermission = false}) async {
    loading = true;
    error = null;
    notifyListeners();

    // اختيار يدوي محفوظ: بنستخدمه ومش بنسأل عن الموقع أصلًا.
    final saved = Settings.instance.manualCity;
    if (saved != null) {
      for (final city in kCities) {
        if (city.name == saved) {
          manualCityName = city.name;
          latitude = city.latitude;
          longitude = city.longitude;
          usingFallback = false;
          needCityChoice = false;
          locationLabel = city.label;
          await _loadTimes();
          loading = false;
          notifyListeners();
          unawaited(rescheduleNotifications());
          return;
        }
      }
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const _LocationProblem('خدمة الموقع مقفولة في الجهاز');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && askPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const _LocationProblem(
            'الموقع ممنوع من إعدادات التطبيق — اختار مدينتك من القائمة');
      }
      if (permission == LocationPermission.denied) {
        throw const _LocationProblem('لم يُسمح بالوصول إلى الموقع — اختار مدينتك');
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 25),
      ).timeout(const Duration(seconds: 30));
      latitude = position.latitude;
      longitude = position.longitude;
      usingFallback = false;
      needCityChoice = false;
      final near = nearestCity(latitude, longitude);
      locationLabel = near != null
          ? 'موقعك الحالي — ${near.name}'
          : 'موقعك الحالي (${latitude.toStringAsFixed(2)}, ${longitude.toStringAsFixed(2)})';
      _watchPosition();
    } catch (e) {
      error = e is _LocationProblem
          ? e.message
          : 'تعذّر تحديد موقعك — اختار مدينتك من القائمة';
      needCityChoice = true;
      usingFallback = false;
      // من غير اختيار صامت للقاهرة: بنسيب آخر موقع معروف أو بنستنى اختياره.
      final near = nearestCity(latitude, longitude);
      locationLabel = manualCityName ??
          (near != null ? near.label : 'اختار مدينتك لتحديد المواقيت');
    }
    await _loadTimes();
    loading = false;
    notifyListeners();
    unawaited(rescheduleNotifications());
  }

  /// يتابع تغيّر الموقع ويعيد الحساب لما يبعد ٥ كم.
  void _watchPosition() {
    _positionWatch?.cancel();
    _positionWatch = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 5000,
      ),
    ).listen((position) {
      final moved = _distanceKm(latitude, longitude, position.latitude,
              position.longitude) >
          4.5;
      if (!moved || manualCityName != null) return;
      latitude = position.latitude;
      longitude = position.longitude;
      final near = nearestCity(latitude, longitude);
      locationLabel = near != null
          ? 'موقعك الحالي — ${near.name}'
          : 'موقعك الحالي (${latitude.toStringAsFixed(2)}, ${longitude.toStringAsFixed(2)})';
      notifyListeners();
      unawaited(_loadTimes().then((_) {
        notifyListeners();
        unawaited(rescheduleNotifications());
      }));
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _positionWatch?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  /// يحمّل مواقيت اليوم من AlAdhan (الطريقة المصرية)، ولو الشبكة وقعت
  /// يستخدم آخر كاش، ولو مفيش كاش يحسب محليًا.
  Future<void> _loadTimes() async {
    final today = DateTime.now();
    Map<Prayer, DateTime>? remote;
    try {
      remote = await AladhanService.instance.timesFor(
        day: today,
        latitude: latitude,
        longitude: longitude,
      );
    } catch (_) {
      remote = null;
    }
    if (remote != null && remote.length >= 5) {
      times = PrayerTimes(remote);
      timesSource = 'AlAdhan — الطريقة المصرية';
    } else {
      times = PrayerTimes.compute(
        latitude: latitude,
        longitude: longitude,
        date: today,
      );
      timesSource = 'حساب محلي (بدون إنترنت)';
    }
  }

  /// يبني خطة ٧ أيام قادمة ويثبّتها في نظام الإشعارات.
  Future<int> rescheduleNotifications() async {
    try {
      final settings = Settings.instance;
      final planSettings = settings.planSettings;
      final base = DateTime.now();
      final today = DateTime(base.year, base.month, base.day);
      final plan = <PlannedNotification>[];
      for (var i = 0; i < NotificationIds.maxDaysAhead; i++) {
        final day = today.add(Duration(days: i));
        Map<Prayer, DateTime>? dayTimes;
        if (i == 0 && times != null) {
          dayTimes = times!.times;
        } else {
          try {
            dayTimes = await AladhanService.instance.timesFor(
              day: day,
              latitude: latitude,
              longitude: longitude,
            );
          } catch (_) {
            dayTimes = null;
          }
          dayTimes ??= PrayerTimes.compute(
            latitude: latitude,
            longitude: longitude,
            date: day,
          ).times;
        }
        plan.addAll(buildDailyPlan(
          day: day,
          times: dayTimes,
          settings: planSettings,
          dayIndex: i,
        ));
      }
      return await NotificationService.instance.applyPlan(plan);
    } catch (e) {
      debugPrint('rescheduleNotifications failed: $e');
      return 0;
    }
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

class _LocationProblem implements Exception {
  const _LocationProblem(this.message);
  final String message;
  @override
  String toString() => message;
}
