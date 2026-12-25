import 'package:flutter/material.dart';

import '../core/design.dart';
import '../main.dart' show themeModeNotifier;
import '../services/settings.dart';
import '../screens/notifications_screen.dart';
import '../screens/storage_screen.dart';

/// لوحة الإعدادات: الوضع الليلي/النهاري وحجم الخط.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const SettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = Settings.instance;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('الإعدادات',
                style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            const Text('المظهر',
                style: TextStyle(fontFamily: AppText.ui, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: themeModeNotifier,
              builder: (context, mode, _) {
                return SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.light, label: Text('نهاري')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('ليلي')),
                    ButtonSegment(value: ThemeMode.system, label: Text('الجهاز')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (value) async {
                    final selected = value.first;
                    themeModeNotifier.value = selected;
                    await settings.setThemeMode(switch (selected) {
                      ThemeMode.light => ThemeModeKey.light,
                      ThemeMode.dark => ThemeModeKey.dark,
                      ThemeMode.system => ThemeModeKey.system,
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 22),
            const Text('حجم الخط',
                style: TextStyle(fontFamily: AppText.ui, fontWeight: FontWeight.w600)),
            ValueListenableBuilder<double>(
              valueListenable: textScale,
              builder: (context, scale, _) {
                return Row(
                  children: [
                    const Text('أ', style: TextStyle(fontFamily: AppText.ui, fontSize: 13)),
                    Expanded(
                      child: Slider(
                        value: scale,
                        min: 0.85,
                        max: 1.35,
                        divisions: 10,
                        label: '${(scale * 100).round()}%',
                        onChanged: (value) => textScale.value = value,
                      ),
                    ),
                    const Text('أ',
                        style: TextStyle(
                            fontFamily: AppText.ui,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('الإشعارات والتنبيهات',
                  style: TextStyle(fontFamily: AppText.ui, fontSize: 14)),
              subtitle: const Text('أذكار وأذان وتنبيهات قبل وبعد الصلاة',
                  style: TextStyle(fontFamily: AppText.ui, fontSize: 11)),
              trailing: const Icon(Icons.chevron_left, size: 18),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.sd_storage_outlined),
              title: const Text('المساحة المستخدمة',
                  style: TextStyle(fontFamily: AppText.ui, fontSize: 14)),
              subtitle: const Text('حجم التحميلات على الجهاز ومسحها',
                  style: TextStyle(fontFamily: AppText.ui, fontSize: 11)),
              trailing: const Icon(Icons.chevron_left, size: 18),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const StorageScreen()),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              'النص القرآني يستخدم خط أميري قرآن المدمج، والواجهة خط تجوال.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
