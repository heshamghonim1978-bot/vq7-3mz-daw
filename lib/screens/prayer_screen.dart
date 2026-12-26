import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter_compass/flutter_compass.dart';

import '../core/design.dart';
import '../widgets/city_picker.dart';
import '../data/prayer_times.dart';
import '../services/prayer_controller.dart';
import 'notifications_screen.dart';
import '../widgets/app_icons.dart';
import '../widgets/countdown_ring.dart';
import '../core/nav.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final PrayerController _prayer = PrayerController.instance;
  double? _heading;
  dynamic _compass;

  @override
  void initState() {
    super.initState();
    _prayer.addListener(_onChanged);
    _prayer.ensureLoaded();
    try {
      _compass = FlutterCompass.events?.listen((event) {
        if (!mounted) return;
        setState(() => _heading = event.heading);
      });
    } catch (_) {
      _compass = null;
    }
  }

  @override
  void dispose() {
    _prayer.removeListener(_onChanged);
    try {
      _compass?.cancel();
    } catch (_) {}
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  /// يفتح قائمة المدن ويطبّق الاختيار (أو يرجع لموقع الجهاز).
  Future<void> _pickCity() async {
    final choice = await showCityPicker(context, current: _prayer.manualCityName);
    if (choice == null || !mounted) return;
    if (choice.useDevice) {
      await _prayer.useDeviceLocation();
    } else if (choice.city != null) {
      await _prayer.useCity(choice.city!);
    }
  }

  String _format(DateTime? time) =>
      time == null ? '—' : '${_two(time.hour)}:${_two(time.minute)}';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final times = _prayer.times;
    final hijri = HijriDate.fromGregorian(DateTime.now());
    final next = _prayer.nextPrayer;
    final qibla = qiblaBearing(_prayer.latitude, _prayer.longitude);

    return Scaffold(
      appBar: AppBar(
        title: const Text('المواقيت والقبلة'),
        actions: [
          IconButton(
            tooltip: 'الأذان والتنبيهات',
            onPressed: () => Navigator.of(context).push(
              noorRoute<void>(const NotificationsScreen()),
            ),
            icon: const Icon(Icons.notifications_none),
          ),
          IconButton(
            tooltip: 'تحديث الموقع',
            onPressed: _prayer.refresh,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: IslamicPattern(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppPalette.green, AppPalette.greenDeep],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppPalette.gold.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  CountdownRing(
                    progress: _prayer.progressToNext,
                    label: next?.arabic ?? '—',
                    subLabel: '${_prayer.remainingToNext.inHours} س '
                        '${_prayer.remainingToNext.inMinutes % 60} د',
                    size: 116,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hijri.label,
                            style: const TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.paper)),
                        const SizedBox(height: 4),
                        Text(
                          'التاريخ الهجري بالحساب الفلكي وقد يختلف يومًا',
                          style: TextStyle(
                              fontFamily: AppText.ui,
                              fontSize: 10,
                              color: AppPalette.paper.withValues(alpha: 0.6)),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _pickCity,
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            children: [
                              const Icon(Icons.place_outlined,
                                  size: 14, color: AppPalette.paper),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _prayer.locationLabel,
                                  maxLines: 2,
                                  style: TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 11,
                                      color: AppPalette.paper
                                          .withValues(alpha: 0.9)),
                                ),
                              ),
                              Text('تغيير',
                                  style: TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 10,
                                      color: AppPalette.gold
                                          .withValues(alpha: 0.95))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_prayer.loading) const LinearProgressIndicator(minHeight: 2),
            if (_prayer.error != null)
              Card(
                color: isDark ? AppPalette.green : Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.location_off_outlined, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _prayer.error!,
                              style: const TextStyle(
                                  fontFamily: AppText.ui, fontSize: 12, height: 1.6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () async {
                                await _prayer.useDeviceLocation();
                              },
                              icon: const Icon(Icons.my_location, size: 18),
                              label: const Text('استخدم موقعي',
                                  style: TextStyle(fontFamily: AppText.ui)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickCity,
                              icon: const Icon(Icons.place_outlined, size: 18),
                              label: const Text('اختار مدينتي',
                                  style: TextStyle(fontFamily: AppText.ui)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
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
                        prayer == Prayer.sunrise
                            ? Icons.wb_twilight
                            : Icons.access_time,
                        color: prayer == next ? AppPalette.gold : null,
                        size: 20,
                      ),
                      title: Text(
                        prayer.arabic,
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontWeight: prayer == next
                              ? FontWeight.w700
                              : FontWeight.normal,
                        ),
                      ),
                      trailing: Text(
                        _format(times?[prayer]),
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 15,
                          fontWeight: prayer == next
                              ? FontWeight.w700
                              : FontWeight.normal,
                          color: prayer == next ? AppPalette.gold : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(AppIcons.qibla,
                            size: 18,
                            color: isDark ? AppPalette.gold : AppPalette.green),
                        const SizedBox(width: 8),
                        const Text('اتجاه القبلة',
                            style: TextStyle(
                                fontFamily: AppText.ui,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 170,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(Icons.circle_outlined,
                              size: 160,
                              color: (isDark ? AppPalette.gold : AppPalette.green)
                                  .withValues(alpha: 0.25)),
                          Transform.rotate(
                            angle: _heading == null
                                ? 0
                                : (qibla - _heading!) * math.pi / 180,
                            child: Icon(
                              Icons.navigation,
                              size: 92,
                              color: isDark ? AppPalette.gold : AppPalette.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'القبلة على ${qibla.toStringAsFixed(1)}° من الشمال',
                      style: const TextStyle(
                          fontFamily: AppText.ui, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _heading == null
                          ? 'البوصلة غير متاحة على هذا الجهاز — استخدم الرقم مع بوصلة الجهاز'
                          : 'وجّه أعلى الشاشة إلى الشمال ثم اتبع السهم',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
