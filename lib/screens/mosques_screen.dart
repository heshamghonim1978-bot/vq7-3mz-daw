import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/design.dart';
import '../data/mosque_service.dart';
import '../services/prayer_controller.dart';
import '../widgets/app_icons.dart';

class MosquesScreen extends StatefulWidget {
  const MosquesScreen({super.key});

  @override
  State<MosquesScreen> createState() => _MosquesScreenState();
}

class _MosquesScreenState extends State<MosquesScreen> {
  final PrayerController _prayer = PrayerController.instance;
  List<Mosque>? _mosques;
  String? _error;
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
      _error = null;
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
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _loading = false);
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
            if (_error != null) {
              return _message(
                isDark,
                icon: Icons.cloud_off,
                title: 'تعذّر جلب المساجد',
                body: '$_error\nجرّب تاني، ولو المشكلة مستمرة يبقى خدمة الخرائط مش متاحة دلوقتي.',
                action: _load,
              );
            }
            final mosques = _mosques ?? const <Mosque>[];
            if (mosques.isEmpty) {
              return _message(
                isDark,
                icon: Icons.location_searching,
                title: 'مفيش مساجد مسجّلة حولك',
                body: 'OpenStreetMap ما فيهاش مساجد مسجّلة في نطاق 2.5 كم من موقعك. '
                    'ده نقص في بيانات الخريطة، مش معناها إن مفيش مساجد.',
                action: _load,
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

  Widget _message(
    bool isDark, {
    required IconData icon,
    required String title,
    required String body,
    required VoidCallback action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 42, color: isDark ? AppPalette.gold : AppPalette.green),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? AppPalette.paper : AppPalette.green,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 12,
                height: 1.7,
                color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: action,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة',
                  style: TextStyle(fontFamily: AppText.ui)),
            ),
          ],
        ),
      ),
    );
  }
}
