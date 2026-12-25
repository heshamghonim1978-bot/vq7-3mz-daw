import 'package:flutter/material.dart';

import '../core/design.dart';
import '../widgets/app_icons.dart';
import '../widgets/settings_sheet.dart';
import 'calendar_screen.dart';
import 'channels_screen.dart';
import 'dreams_screen.dart';
import 'library_screen.dart';
import 'tafsir_screen.dart';
import 'hadith_screen.dart';
import 'hifz_screen.dart';
import 'mosques_screen.dart';
import 'sources_screen.dart';
import 'prayer_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = <_MoreItem>[
      _MoreItem('المواقيت والقبلة', AppIcons.mosque, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PrayerScreen()),
        );
      }),
      _MoreItem('الحفظ والمراجعة', AppIcons.quran, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HifzScreen()),
        );
      }),
      _MoreItem('الحديث الشريف', AppIcons.hadith, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HadithScreen()),
        );
      }),
      _MoreItem('التقويم والمناسبات', AppIcons.calendar, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const CalendarScreen()),
        );
      }),
      _MoreItem('المساجد المجاورة', AppIcons.mosque, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const MosquesScreen()),
        );
      }),
      _MoreItem('قناة القرآن', AppIcons.tv, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ChannelsScreen()),
        );
      }),
      _MoreItem('تفسير الأحلام', AppIcons.moonStar, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const DreamsScreen()),
        );
      }),
      _MoreItem('التفسير', AppIcons.quran, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const TafsirScreen()),
        );
      }),
      _MoreItem('المكتبة', AppIcons.hadith, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const LibraryScreen()),
        );
      }),
      _MoreItem('المصادر والتراخيص', AppIcons.more, available: true, onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SourcesScreen()),
        );
      }),
    ];

    return Scaffold(
      body: IslamicPattern(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              Text(
                'المزيد',
                style: TextStyle(
                  fontFamily: AppText.ui,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppPalette.paper : AppPalette.green,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF10331F) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppPalette.gold.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/branding/logo.jpg',
                        width: 62,
                        height: 62,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'نور القرآن',
                            style: TextStyle(
                              fontFamily: AppText.ui,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppPalette.paper : AppPalette.green,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'قرآن كريم · أذكار · مواقيت الصلاة',
                            style: TextStyle(
                              fontFamily: AppText.ui,
                              fontSize: 11.5,
                              color: isDark
                                  ? const Color(0xFF8FA39A)
                                  : AppPalette.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (final item in items) ...[
                _tile(context, item, isDark),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 6),
              _tile(
                context,
                _MoreItem('الإعدادات', AppIcons.settings,
                    available: true, onTap: () => SettingsSheet.show(context)),
                isDark,
              ),
              const SizedBox(height: 22),
              Center(
                child: Text(
                  'نسخة تجريبية 0.2.0 — مجاني بالكامل، بلا إعلانات ولا حسابات',
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 10,
                    color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, _MoreItem item, bool isDark) {
    return Opacity(
      opacity: item.available ? 1 : 0.55,
      child: Material(
        color: isDark ? AppPalette.green : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: item.available
              ? item.onTap
              : () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${item.title} — قريبًا')),
                  ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? AppPalette.gold.withValues(alpha: 0.14)
                    : AppPalette.green.withValues(alpha: 0.07),
              ),
            ),
            child: Row(
              children: [
                AppIcon(item.icon,
                    size: 22, color: isDark ? AppPalette.gold : AppPalette.green),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppPalette.paper : AppPalette.green,
                    ),
                  ),
                ),
                if (!item.available)
                  Text(
                    'قريبًا',
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 11,
                      color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                    ),
                  )
                else
                  Icon(Icons.chevron_left,
                      size: 20,
                      color: isDark ? AppPalette.gold : AppPalette.green),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreItem {
  _MoreItem(this.title, this.icon, {this.available = false, this.onTap});

  final String title;
  final String icon;
  final bool available;
  final VoidCallback? onTap;
}
