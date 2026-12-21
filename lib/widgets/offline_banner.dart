import 'package:flutter/material.dart';

import '../core/design.dart';
import '../services/connectivity_service.dart';

/// شريط صغير يظهر لما يكون مفيش إنترنت.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = ConnectivityService.instance;
    return AnimatedBuilder(
      animation: connectivity,
      builder: (context, _) {
        if (connectivity.online) return const SizedBox.shrink();
        return Material(
          color: AppPalette.gold.withValues(alpha: 0.18),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, size: 15, color: AppPalette.gold),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'مفيش إنترنت — المصحف والأذكار والمواقيت شغالين، والباقي محتاج اتصال',
                      style: TextStyle(fontFamily: AppText.ui, fontSize: 11),
                    ),
                  ),
                  InkWell(
                    onTap: connectivity.check,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        'إعادة الفحص',
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.gold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
