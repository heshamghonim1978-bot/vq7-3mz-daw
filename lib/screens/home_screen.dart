import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/adhkar_repository.dart';
import '../data/prayer_times.dart';
import '../services/prayer_controller.dart';
import '../services/settings.dart';
import '../widgets/app_icons.dart';
import '../widgets/countdown_ring.dart';
import '../widgets/settings_sheet.dart';
import 'dreams_screen.dart';
import 'library_screen.dart';
import 'tafsir_screen.dart';
import 'tasbih_screen.dart';
import 'calendar_screen.dart';
import 'channels_screen.dart';
import 'hadith_screen.dart';
import 'hifz_screen.dart';
import 'mosques_screen.dart';
import 'prayer_screen.dart';
import 'reciters_screen.dart';
import '../core/nav.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _gregorianMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  static const _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  final PrayerController _prayer = PrayerController.instance;

  @override
  void initState() {
    super.initState();
    _prayer.addListener(_onPrayerChanged);
    _prayer.ensureLoaded();
  }

  @override
  void dispose() {
    _prayer.removeListener(_onPrayerChanged);
    super.dispose();
  }

  void _onPrayerChanged() {
    if (mounted) setState(() {});
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  String _time(DateTime? time) =>
      time == null ? '—' : '${_two(time.hour)}:${_two(time.minute)}';

  String _countdown(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    return '$hours س $minutes د';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = _prayer.now;
    final hijri = HijriDate.fromGregorian(now);
    final next = _prayer.nextPrayer;
    final nextTime = _prayer.nextTime;

    return Scaffold(
      body: IslamicPattern(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _prayer.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              children: [
                _header(context, now, hijri, isDark),
                const SizedBox(height: 16),
                _prayerCard(context, isDark, next, nextTime),
                const SizedBox(height: 14),
                _timesStrip(context, isDark),
                const SizedBox(height: 18),
                _sectionTitle(context, 'الأقسام'),
                const SizedBox(height: 10),
                _sectionsGrid(context, isDark),
                const SizedBox(height: 18),
                _dhikrCard(context, isDark),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'نص المصحف: Tanzil.net — التلاوة: mp3quran.net',
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 10,
                      color: isDark
                          ? AppPalette.paper.withValues(alpha: 0.45)
                          : AppPalette.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, DateTime now, HijriDate hijri, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'السلام عليكم',
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppPalette.paper : AppPalette.green,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${hijri.label}  •  ${_weekdays[now.weekday - 1]} ${now.day} '
                    '${_gregorianMonths[now.month - 1]} ${now.year}',
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 12,
                      color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'الإعدادات',
              onPressed: () => SettingsSheet.show(context),
              icon: AppIcon(
                AppIcons.settings,
                size: 22,
                color: isDark ? AppPalette.gold : AppPalette.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _prayer.refresh,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isDark
                  ? AppPalette.greenSoft
                  : AppPalette.green.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.place_outlined,
                    size: 14,
                    color: isDark ? AppPalette.gold : AppPalette.green),
                const SizedBox(width: 6),
                Text(
                  _prayer.locationLabel,
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 11,
                    color: isDark ? AppPalette.paper : AppPalette.green,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _stripChip(
              icon: Icons.access_time,
              text: _timezoneLabel(now),
              isDark: isDark,
            ),
            const SizedBox(width: 8),
            _stripChip(
              icon: Icons.nights_stay_outlined,
              text: hijri.label,
              isDark: isDark,
            ),
          ],
        ),
      ],
    );
  }

  String _timezoneLabel(DateTime now) {
    final offset = now.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final hours = offset.inHours.abs().toString().padLeft(2, '0');
    final minutes = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return 'UTC$sign$hours:$minutes';
  }

  Widget _stripChip({
    required IconData icon,
    required String text,
    required bool isDark,
  }) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark
              ? AppPalette.greenSoft
              : AppPalette.green.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 13, color: isDark ? AppPalette.gold : AppPalette.green),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppText.ui,
                  fontSize: 11,
                  color: isDark ? AppPalette.paper : AppPalette.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _prayerCard(
      BuildContext context, bool isDark, Prayer? next, DateTime? nextTime) {
    return Container(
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
            label: next == null ? '—' : next.arabic,
            subLabel: _countdown(_prayer.remainingToNext),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الصلاة القادمة',
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 12,
                    color: AppPalette.paper.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  next == null ? 'جارٍ الحساب' : next.arabic,
                  style: const TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.paper,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _time(nextTime),
                  style: const TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.gold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'طريقة الحساب: الهيئة المصرية',
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 10,
                    color: AppPalette.paper.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _timesStrip(BuildContext context, bool isDark) {
    final times = _prayer.times;
    const order = [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha];
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: order.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final prayer = order[index];
          final isNext = _prayer.nextPrayer == prayer;
          return Container(
            width: 78,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: isNext
                  ? AppPalette.gold.withValues(alpha: isDark ? 0.22 : 0.16)
                  : (isDark ? AppPalette.green : Colors.white),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isNext
                    ? AppPalette.gold
                    : (isDark
                        ? AppPalette.gold.withValues(alpha: 0.12)
                        : AppPalette.green.withValues(alpha: 0.08)),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  prayer.arabic,
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppPalette.paper : AppPalette.green,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _time(times?[prayer]),
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 13,
                    color: isNext
                        ? AppPalette.gold
                        : (isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: AppText.ui,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).brightness == Brightness.dark
            ? AppPalette.paper
            : AppPalette.green,
      ),
    );
  }

  /// شبكة الأقسام: كل مربع بيفتح شاشة حقيقية — مفيش عنصر شكله زرار ومش بيعمل حاجة.
  Widget _sectionsGrid(BuildContext context, bool isDark) {
    final items = <({String label, String icon, VoidCallback onTap})>[
      (label: 'المصحف', icon: AppIcons.quran, onTap: () => widget.onSelectTab(1)),
      (label: 'الأذكار', icon: AppIcons.adhkar, onTap: () => widget.onSelectTab(3)),
      (
        label: 'المواقيت والقبلة',
        icon: AppIcons.qibla,
        onTap: () => _push(const PrayerScreen())
      ),
      (label: 'الإذاعات', icon: AppIcons.radio, onTap: () => widget.onSelectTab(2)),
      (
        label: 'قنوات القرآن',
        icon: AppIcons.tv,
        onTap: () => _push(const ChannelsScreen())
      ),
      (
        label: 'الحديث الشريف',
        icon: AppIcons.hadith,
        onTap: () => _push(const HadithScreen())
      ),
      (
        label: 'التقويم والمناسبات',
        icon: AppIcons.calendar,
        onTap: () => _push(const CalendarScreen())
      ),
      (
        label: 'المساجد المجاورة',
        icon: AppIcons.mosque,
        onTap: () => _push(const MosquesScreen())
      ),
      (
        label: 'الحفظ والمراجعة',
        icon: AppIcons.quran,
        onTap: () => _push(const HifzScreen())
      ),
      (
        label: 'القرّاء',
        icon: AppIcons.radio,
        onTap: () => _push(const RecitersScreen())
      ),
      (
        label: 'تفسير الأحلام',
        icon: AppIcons.moonStar,
        onTap: () => _push(const DreamsScreen())
      ),
      (
        label: 'المكتبة',
        icon: AppIcons.hadith,
        onTap: () => _push(const LibraryScreen())
      ),
      (
        label: 'التفسير',
        icon: AppIcons.quran,
        onTap: () => _push(const TafsirScreen())
      ),
      (
        label: 'المسبحة',
        icon: AppIcons.adhkar,
        onTap: () => _push(const TasbihScreen())
      ),
      (
        label: 'الإعدادات',
        icon: AppIcons.settings,
        onTap: () => SettingsSheet.show(context)
      ),
    ];
    final tv = isTvLayout(context);
    return GridView.count(
      crossAxisCount: tv ? 4 : 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: tv ? 1.15 : 0.95,
      children: [
        for (var i = 0; i < items.length; i++)
          InkWell(
            // على التلفاز يبدأ التركيز من أول قسم حتى يظهر للريموت مكانه.
            autofocus: tv && i == 0,
            borderRadius: BorderRadius.circular(18),
            onTap: items[i].onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppPalette.green : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? AppPalette.gold.withValues(alpha: 0.16)
                      : AppPalette.green.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(items[i].icon,
                      size: tv ? 34 : 26,
                      color: isDark ? AppPalette.gold : AppPalette.green),
                  const SizedBox(height: 8),
                  Text(
                    items[i].label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: tv ? 15 : 11,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppPalette.paper : AppPalette.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _push(Widget screen) {
    Navigator.of(context).push(noorRoute<void>(screen));
  }

  Widget _dhikrCard(BuildContext context, bool isDark) {
    final categories = AdhkarRepository.instance.categories;
    if (categories.isEmpty) return const SizedBox.shrink();
    final items = categories.first.items;
    if (items.isEmpty) return const SizedBox.shrink();
    final index = DateTime.now().day % items.length;
    final dhikr = items[index];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppPalette.green : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIcon(AppIcons.adhkar, size: 18, color: AppPalette.gold),
              const SizedBox(width: 8),
              Text(
                'ذكر اليوم',
                style: TextStyle(
                  fontFamily: AppText.ui,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppPalette.paper : AppPalette.green,
                ),
              ),
              const Spacer(),
              Text(
                categories.first.title,
                style: TextStyle(
                  fontFamily: AppText.ui,
                  fontSize: 10,
                  color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            dhikr.text,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppText.quran,
              fontSize: 16,
              height: 2.0,
              color: isDark ? AppPalette.paper : AppPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}
