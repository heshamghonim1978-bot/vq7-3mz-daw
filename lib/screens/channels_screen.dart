import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../core/design.dart';
import '../data/quran_channels.dart';
import '../widgets/app_icons.dart';
import '../core/nav.dart';

class ChannelsScreen extends StatelessWidget {
  const ChannelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('قناة القرآن')),
      body: IslamicPattern(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          itemCount: kQuranChannels.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == kQuranChannels.length) {
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'روابط القنوات اتعاد فحصها في 28 ديسمبر 2026. '
                  'إعادة البث داخل تطبيق تحتاج إذن كل جهة قبل النشر.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 10,
                    color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                  ),
                ),
              );
            }
            final channel = kQuranChannels[index];
            return Material(
              color: isDark ? AppPalette.green : Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  noorRoute<void>(ChannelPlayerScreen(channel: channel)),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppPalette.gold.withValues(alpha: 0.12)
                          : AppPalette.green.withValues(alpha: 0.07),
                    ),
                  ),
                  child: Row(
                    children: [
                      AppIcon(AppIcons.tv,
                          size: 22, color: isDark ? AppPalette.gold : AppPalette.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              channel.name,
                              style: TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark ? AppPalette.paper : AppPalette.green,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${channel.country} • ${channel.broadcaster}',
                              style: TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 11,
                                color: isDark
                                    ? const Color(0xFFB9C7C0)
                                    : AppPalette.inkSoft,
                              ),
                            ),
                            if (channel.note != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                channel.note!,
                                style: TextStyle(
                                  fontFamily: AppText.ui,
                                  fontSize: 10,
                                  color: isDark
                                      ? const Color(0xFF8FA39A)
                                      : AppPalette.inkSoft,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Icon(Icons.play_circle_outline,
                          color: isDark ? AppPalette.gold : AppPalette.green),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class ChannelPlayerScreen extends StatefulWidget {
  const ChannelPlayerScreen({super.key, required this.channel});

  final QuranChannel channel;

  @override
  State<ChannelPlayerScreen> createState() => _ChannelPlayerScreenState();
}

class _ChannelPlayerScreenState extends State<ChannelPlayerScreen> {
  VideoPlayerController? _controller;
  String? _error;
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _initializing = true;
      _error = null;
    });
    final urls = widget.channel.playUrls;
    for (var i = 0; i < urls.length; i++) {
      VideoPlayerController? controller;
      try {
        controller = VideoPlayerController.networkUrl(Uri.parse(urls[i]));
        await controller.initialize().timeout(const Duration(seconds: 20));
        await controller.play();
        if (!mounted) {
          await controller.dispose();
          return;
        }
        final old = _controller;
        setState(() {
          _controller = controller;
          _initializing = false;
        });
        await old?.dispose();
        debugPrint('channel ${widget.channel.id}: شغال على ${urls[i]}');
        return;
      } catch (error) {
        // السبب التقني في اللوج بس؛ المستخدم يشوف رسالة عربية.
        debugPrint('channel ${widget.channel.id}: فشل ${urls[i]} — $error');
        await controller?.dispose();
      }
    }
    if (!mounted) return;
    setState(() {
      _error = 'تعذّر تشغيل ${widget.channel.name} الآن.\n'
          'البث ممكن يكون متوقف مؤقتًا أو محجوب على شبكتك. جرّب تاني بعد شوية.';
      _initializing = false;
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.channel.name,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 15)),
      ),
      body: Center(
        child: _initializing
            ? const CircularProgressIndicator(color: AppPalette.gold)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.tv_off, color: Colors.white70, size: 42),
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppText.ui,
                            color: Colors.white70,
                            fontSize: 12,
                            height: 1.7,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _start,
                          icon: const Icon(Icons.refresh),
                          label: const Text('إعادة المحاولة',
                              style: TextStyle(fontFamily: AppText.ui)),
                        ),
                      ],
                    ),
                  )
                : AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio == 0
                        ? 16 / 9
                        : _controller!.value.aspectRatio,
                    child: VideoPlayer(_controller!),
                  ),
      ),
    );
  }
}
