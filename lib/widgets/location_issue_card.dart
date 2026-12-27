import 'package:flutter/material.dart';

import '../core/design.dart';
import '../services/prayer_controller.dart' show LocationIssue, locationIssueText;

/// بطاقة حالة الموقع في شاشة المواقيت.
///
/// كل حالة ليها نصها وزرّها: خدمة الموقع مقفولة في النظام ≠ إذن التطبيق
/// المرفوض ≠ المرفوض نهائيًا ≠ فشل تحديد الموقع.
class LocationIssueCard extends StatelessWidget {
  const LocationIssueCard({
    super.key,
    required this.issue,
    required this.message,
    required this.loading,
    required this.onPrimary,
    required this.onPickCity,
    required this.isDark,
  });

  final LocationIssue issue;
  final String message;
  final bool loading;
  final VoidCallback onPrimary;
  final VoidCallback onPickCity;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final (icon, primaryLabel) = switch (issue) {
      LocationIssue.serviceDisabled => (Icons.location_disabled, 'إعدادات الموقع'),
      LocationIssue.permissionDeniedForever => (
          Icons.settings_outlined,
          'إعدادات التطبيق'
        ),
      LocationIssue.permissionDenied => (Icons.my_location, 'استخدم موقعي'),
      LocationIssue.lookupFailed => (Icons.refresh, 'جرّب تاني'),
      LocationIssue.none => (Icons.location_on, ''),
    };
    final text = message.isEmpty ? locationIssueText(issue) : message;
    return Card(
      color: isDark ? AppPalette.green : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(
                        fontFamily: AppText.ui, fontSize: 12, height: 1.6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: loading ? null : onPrimary,
                    icon: Icon(icon, size: 18),
                    label: Text(primaryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: AppText.ui)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onPickCity,
                    icon: const Icon(Icons.place_outlined, size: 18),
                    label: const Text('اختار مدينتي',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontFamily: AppText.ui)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
