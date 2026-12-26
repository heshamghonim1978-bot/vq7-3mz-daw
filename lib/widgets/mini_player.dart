import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/design.dart';
import '../services/player_service.dart';
import 'app_icons.dart';

/// مشغل مصغر ثابت فوق الشريط السفلي، يظهر طول ما في صوت شغال.
class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key, this.onOpen});

  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final player = PlayerService.instance;
    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        if (player.title == null) return const SizedBox.shrink();
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Material(
          color: isDark ? AppPalette.greenSoft : AppPalette.green,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              child: Row(
                children: [
                  const AppIcon(AppIcons.radio, size: 20, color: AppPalette.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          player.title ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppText.ui,
                            color: AppPalette.paper,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (player.subtitle != null)
                          Text(
                            player.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppText.ui,
                              color: AppPalette.paper.withValues(alpha: 0.65),
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  StreamBuilder(
                    stream: player.player.playerStateStream,
                    builder: (context, snapshot) {
                      final playing = snapshot.data?.playing ?? false;
                      return IconButton(
                        onPressed: player.toggle,
                        icon: Icon(
                          playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                          color: AppPalette.gold,
                          size: 34,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    onPressed: player.stop,
                    icon: Icon(
                      Icons.close,
                      color: AppPalette.paper.withValues(alpha: 0.7),
                      size: 20,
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

/// لوحة المشغل الكامل: تُفتح من المشغل المصغر.
class FullPlayerSheet extends StatelessWidget {
  const FullPlayerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FullPlayerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerService.instance;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      decoration: const BoxDecoration(
        color: AppPalette.greenDeep,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: AnimatedBuilder(
        animation: player,
        builder: (context, _) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: AppPalette.paper.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const AppIcon(AppIcons.radio, size: 42, color: AppPalette.gold),
              const SizedBox(height: 14),
              Text(
                player.title ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppText.ui,
                  color: AppPalette.paper,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                player.subtitle ?? '',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppText.ui,
                  color: AppPalette.paper.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: player.stop,
                    icon: const Icon(Icons.stop_circle_outlined,
                        color: AppPalette.paper, size: 34),
                  ),
                  const SizedBox(width: 18),
                  StreamBuilder(
                    stream: player.player.playerStateStream,
                    builder: (context, snapshot) {
                      final playing = snapshot.data?.playing ?? false;
                      final busy = snapshot.data?.processingState ==
                              ProcessingState.loading ||
                          snapshot.data?.processingState == ProcessingState.buffering;
                      return TvTap(
                        circle: true,
                        onTap: player.toggle,
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: const BoxDecoration(
                            color: AppPalette.gold,
                            shape: BoxShape.circle,
                          ),
                          child: busy
                              ? const Padding(
                                  padding: EdgeInsets.all(20),
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: AppPalette.greenDeep),
                                )
                              : Icon(
                                  playing ? Icons.pause : Icons.play_arrow,
                                  color: AppPalette.greenDeep,
                                  size: 36,
                                ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 18),
                  IconButton(
                    onPressed: () => _sleepMenu(context, player),
                    icon: const Icon(Icons.bedtime_outlined,
                        color: AppPalette.paper, size: 30),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                player.sleepRemaining == null
                    ? 'مؤقت النوم غير مفعّل'
                    : 'النوم بعد ${player.sleepRemaining!.inMinutes} دقيقة',
                style: TextStyle(
                  fontFamily: AppText.ui,
                  color: AppPalette.paper.withValues(alpha: 0.6),
                  fontSize: 11,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _sleepMenu(BuildContext context, PlayerService player) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('مؤقت النوم',
                  style: TextStyle(fontFamily: AppText.ui, fontWeight: FontWeight.bold)),
            ),
            for (final minutes in const [15, 30, 45, 60])
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text('$minutes دقيقة',
                    style: const TextStyle(fontFamily: AppText.ui)),
                onTap: () {
                  player.startSleepTimer(Duration(minutes: minutes));
                  Navigator.pop(context);
                },
              ),
            ListTile(
              leading: const Icon(Icons.timer_off_outlined),
              title: const Text('إلغاء المؤقت',
                  style: TextStyle(fontFamily: AppText.ui)),
              onTap: () {
                player.cancelSleepTimer();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
