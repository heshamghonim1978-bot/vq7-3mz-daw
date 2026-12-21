import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

import '../data/prayer_times.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _fallbackLat = 30.0444;
  static const _fallbackLon = 31.2357;

  double _lat = _fallbackLat;
  double _lon = _fallbackLon;
  String _locationLabel = 'القاهرة (موقع افتراضي)';
  bool _loading = true;
  String? _locationError;
  PrayerTimes? _times;
  DateTime _now = DateTime.now();
  double? _heading;
  StreamSubscription<CompassEvent>? _compass;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _locate();
    try {
      _compass = FlutterCompass.events?.listen((event) {
        if (!mounted) return;
        setState(() => _heading = event.heading);
      });
    } catch (_) {
      _compass = null;
    }
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _compass?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _locate() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _locationError = null;
    });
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
      _lat = position.latitude;
      _lon = position.longitude;
      _locationLabel = 'موقعك الحالي (${_lat.toStringAsFixed(3)}, ${_lon.toStringAsFixed(3)})';
    } catch (error) {
      _locationError = '$error';
    }
    _recalculate();
  }

  void _recalculate() {
    final times = PrayerTimes.compute(
      latitude: _lat,
      longitude: _lon,
      date: DateTime.now(),
    );
    if (!mounted) return;
    setState(() {
      _times = times;
      _loading = false;
    });
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  String _format(DateTime? time) => time == null ? '—' : '${_two(time.hour)}:${_two(time.minute)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final times = _times;
    final hijri = HijriDate.fromGregorian(DateTime.now());
    final next = times?.nextPrayer(_now);
    final nextTime = next == null ? null : times?[next];
    var countdown = '';
    if (nextTime != null) {
      var diff = nextTime.difference(_now);
      if (diff.isNegative) diff = diff + const Duration(days: 1);
      countdown = 'بعد ${diff.inHours} س ${_two(diff.inMinutes % 60)} د';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('المواقيت والقبلة'),
        actions: [
          IconButton(
            tooltip: 'تحديث الموقع',
            onPressed: _locate,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            color: theme.colorScheme.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, color: Colors.white70, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        hijri.label,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'التاريخ الهجري بالحساب الفلكي، وقد يختلف يومًا عن الرؤية الشرعية',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    next == null ? 'جارٍ الحساب…' : 'الصلاة القادمة: ${next.arabic} ${_format(nextTime)}',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(countdown, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(_locationLabel, style: const TextStyle(fontSize: 14)),
                  subtitle: _locationError == null
                      ? const Text('طريقة الحساب: الهيئة المصرية العامة للمساحة')
                      : Text('${_locationError!} — النتائج محسوبة على القاهرة'),
                ),
                if (_loading) const LinearProgressIndicator(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (times != null)
            Card(
              child: Column(
                children: [
                  for (final prayer in const [
                    Prayer.fajr,
                    Prayer.sunrise,
                    Prayer.dhuhr,
                    Prayer.asr,
                    Prayer.maghrib,
                    Prayer.isha,
                  ])
                    ListTile(
                      dense: true,
                      leading: Icon(
                        prayer == Prayer.sunrise ? Icons.wb_twilight : Icons.access_time,
                        color: prayer == next ? theme.colorScheme.secondary : null,
                      ),
                      title: Text(
                        prayer.arabic,
                        style: TextStyle(
                          fontWeight: prayer == next ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: Text(
                        _format(times[prayer]),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: prayer == next ? FontWeight.bold : FontWeight.normal,
                          color: prayer == next ? theme.colorScheme.secondary : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('اتجاه القبلة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(Icons.explore_outlined, size: 170, color: theme.hintColor.withValues(alpha: 0.4)),
                        Transform.rotate(
                          angle: (_heading == null
                                  ? 0
                                  : ((qiblaBearing(_lat, _lon) - _heading!) * math.pi / 180)),
                          child: Icon(
                            Icons.navigation,
                            size: 96,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'القبلة على ${qiblaBearing(_lat, _lon).toStringAsFixed(1)}° من الشمال',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _heading == null
                        ? 'البوصلة غير متاحة على هذا الجهاز — استخدم الرقم أعلاه مع بوصلة الجهاز'
                        : 'وجّه أعلى الشاشة إلى الشمال ثم اتبع السهم',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
