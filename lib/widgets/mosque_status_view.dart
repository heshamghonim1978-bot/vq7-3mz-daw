import 'package:flutter/material.dart';

import '../core/design.dart';

/// رسالة حالة في شاشة المساجد (خدمة مش متاحة / مفيش نتايج / محتاجين موقع).
/// مفصولة عشان تتاختبار وتتشاف بصريًا بلا شبكة.
class MosqueStatusView extends StatelessWidget {
  const MosqueStatusView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.onAction,
    required this.isDark,
    this.actionLabel = 'إعادة المحاولة',
  });

  final IconData icon;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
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
              onPressed: onAction,
              icon: const Icon(Icons.refresh),
              label: Text(actionLabel,
                  style: const TextStyle(fontFamily: AppText.ui)),
            ),
          ],
        ),
      ),
    );
  }
}
