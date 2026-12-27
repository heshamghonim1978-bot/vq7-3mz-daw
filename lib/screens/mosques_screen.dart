import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/design.dart';
import '../data/mosque_service.dart';
import '../services/prayer_controller.dart';
import '../widgets/app_icons.dart';
import '../widgets/city_picker.dart';
import '../widgets/location_issue_card.dart';
import '../widgets/mosque_status_view.dart';

class MosquesScreen extends StatefulWidget {
  const MosquesScreen({super.key});

  @override
  State<MosquesScreen> createState() => _MosquesScreenState();
}

class _MosquesScreenState extends State<MosquesScreen> {
  final PrayerController _prayer = PrayerController.instance;
  List<Mosque>? _mosques;
  MosqueFailure? _failure;
  bool _loading = false;
  bool _fromCache = false;
  DateTime? _cachedAt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      await _prayer.ensureLoaded();
      final result = await MosqueService.instance.nearby(
        latitude: _prayer.latitude,
        longitude: _prayer.longitude,
      );
      if (!mounted) return;
      setState(() {
        _mosques = result.mosques;
        _fromCache = result.fromCache;
        _cachedAt = result.cachedAt;
      });
    } on MosqueException catch (error) {
      // نص الاستثناء ما يوصلش للمستخدم — السبب التقني بيتسجل في اللوج بس.
      debugPrint('mosques screen: ${error.cause ?? error.failure}');
      if (!mounted) return;
      setState(() => _failure = error.failure);
    } catch (error) {
      debugPrint('mosques screen: $error');
      if (!mounted) return;
      setState(() => _failure = MosqueFailure.serviceUnavailable);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onLocationPrimary(LocationIssue issue) async {
    switch (issue) {
      case LocationIssue.serviceDisabled:
        await _prayer.openSystemLocationSettings();
        await _prayer.refresh(askPermission: true);
      case LocationIssue.permissionDeniedForever:
        await _prayer.openAppSettings();
        await _prayer.refresh(askPermission: true);
      case LocationIssue.permissionDenied:
        await _prayer.useDeviceLocation();
      case LocationIssue.lookupFailed:
        await _prayer.refresh(askPermission: true);
      case LocationIssue.none:
        return;
    }
    if (!mounted) return;
    if (_prayer.locationIssue == LocationIssue.none) {
      await _load();
    } else {
      setState(() {});
    }
  }

  Future<void> _pickCity() async {
    final choice = await showCityPicker(context, current: _prayer.manualCityName);
    if (choice == null || !mounted) return;
    if (choice.useDevice) {
      await _prayer.useDeviceLocation();
    } else if (choice.city != null) {
      await _prayer.useCity(choice.city!);
    }
    if (!mounted) return;
    if (_prayer.locationIssue == LocationIssue.none) {
      await _load();
    } else {
      setState(() {});
    }
  }

  Future<void> _openMaps(Mosque mosque) async {
    final uri = Uri.parse(MosqueService.mapsUrl(mosque));
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر فتح تطبيق الخرائط')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المساجد المجاورة'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: IslamicPattern(
        child: Builder(
          builder: (context) {
            if (_loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_prayer.locationIssue != LocationIssue.none) {
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LocationIssueCard(
                        issue: _prayer.locationIssue,
                        message: _prayer.locationMessage ?? '',
                        loading: _prayer.loading,
                        onPrimary: () => _onLocationPrimary(_prayer.locationIssue),
                        onPickCity: _pickCity,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'المساجد القريبة بتتحسب من موقعك، فمحتاجين الموقع الأول.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 11,
                          height: 1.7,
                          color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (_failure != null) {
              final failure = _failure!;
              return MosqueStatusView(
                isDark: isDark,
                icon: Icons.cloud_off,
                title: failure == MosqueFailure.noLocation
                    ? 'محتاجين موقعك'
                    : 'الخدمة مش متاحة الآن',
                body: failure == MosqueFailure.noLocation
                    ? 'فعّل إذن الموقع أو اختار مدينتك، وبعدها جرّب تاني.'
                    : 'خدمة الخرائط مش بترد دلوقتي. جرّب تاني بعد شوية.',
                onAction: _load,
              );
            }
            final mosques = _mosques ?? const <Mosque>[];
            if (mosques.isEmpty) {
              return MosqueStatusView(
                isDark: isDark,
                icon: Icons.location_searching,
                title: 'مفيش مساجد مسجّلة حولك',
                body: 'OpenStreetMap ما فيهاش مساجد مسجّلة في نطاق 2.5 كم من موقعك. '
                    'ده نقص في بيانات الخريطة، مش معناها إن مفيش مساجد.',
                onAction: _load,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              itemCount: mosques.length + (_fromCache ? 2 : 1),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (_fromCache && index == 0) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppPalette.gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_off, size: 18, color: AppPalette.gold),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'نتيجة محفوظة من آخر مرة اتصلت بالإنترنت'
                            '${_cachedAt == null ? '' : ' (${_cachedAt!.day}/${_cachedAt!.month}/${_cachedAt!.year})'}'
                            ' — ممكن تكون المساجد الجديدة مش موجودة.',
                            style: const TextStyle(
                                fontFamily: AppText.ui, fontSize: 11, height: 1.6),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final offset = _fromCache ? 1 : 0;
                if (index == mosques.length + offset - 1) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'البيانات ${MosqueService.attribution}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 10,
                        color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                      ),
                    ),
                  );
                }
                final mosque = mosques[index - offset];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppPalette.green : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppPalette.gold.withValues(alpha: 0.12)
                          : AppPalette.green.withValues(alpha: 0.07),
                    ),
                  ),
                  child: Row(
                    children: [
                      AppIcon(AppIcons.mosque,
                          size: 22, color: isDark ? AppPalette.gold : AppPalette.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mosque.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark ? AppPalette.paper : AppPalette.green,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${(mosque.distanceKm ?? 0).toStringAsFixed(2)} كم • '
                              'القبلة ${mosque.qiblaBearing().toStringAsFixed(0)}°',
                              style: TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 11,
                                color: isDark
                                    ? const Color(0xFFB9C7C0)
                                    : AppPalette.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'افتح في الخرائط',
                        onPressed: () => _openMaps(mosque),
                        icon: Icon(Icons.map_outlined,
                            color: isDark ? AppPalette.gold : AppPalette.green),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

}
