import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'core/design.dart';
import 'screens/home_shell.dart';
import 'services/notification_service.dart';
import 'services/settings.dart';

final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.system);

/// حالة التجهيز الأولى. الشاشة تظهر فورًا، والتجهيز يجري بعدها حتى لا يظهر
/// التطبيق فارغًا لو تأخر أي شيء.
final ValueNotifier<bool> bootReady = ValueNotifier<bool>(false);
final ValueNotifier<String?> bootError = ValueNotifier<String?>(null);
final ValueNotifier<bool> backgroundAudioReady = ValueNotifier<bool>(false);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    bootError.value ??= 'خطأ داخلي: ${details.exceptionAsString()}';
  };
  ErrorWidget.builder = (details) => _ErrorCard(
        message: 'تعذّر عرض هذا الجزء: ${details.exceptionAsString()}',
      );
  runApp(const NoorApp());
  unawaited(bootstrap());
}

Future<void> bootstrap() async {
  bootReady.value = false;
  bootError.value = null;

  Settings? loaded;
  try {
    final settings = await Settings.load().timeout(const Duration(seconds: 10));
    loaded = settings;
    themeModeNotifier.value = switch (settings.themeMode) {
      ThemeModeKey.light => ThemeMode.light,
      ThemeModeKey.dark => ThemeMode.dark,
      ThemeModeKey.system => ThemeMode.system,
    };
  } catch (error) {
    bootError.value = 'تعذّر تحميل الإعدادات: $error';
  }

  try {
    await NotificationService.instance.init();
    if (loaded != null && !loaded.notificationsAsked) {
      await NotificationService.instance.requestPermissions();
      await loaded.setNotificationsAsked();
    }
  } catch (_) {
    // الإشعارات مش إلزامية لفتح التطبيق.
  }

  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'eg.noorquran.audio',
      androidNotificationChannelName: 'تشغيل الصوت',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ).timeout(const Duration(seconds: 10));
    backgroundAudioReady.value = true;
  } catch (error) {
    // الصوت يشتغل عادي، لكن التحكم من الإشعار وشاشة القفل بيتوقف.
    backgroundAudioReady.value = false;
    bootError.value ??= 'تشغيل الصوت في الخلفية غير متاح: $error';
  }

  bootReady.value = true;
}

class NoorApp extends StatelessWidget {
  const NoorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'نور القرآن',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          locale: const Locale('ar', 'EG'),
          supportedLocales: const [Locale('ar', 'EG')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            return ValueListenableBuilder<double>(
              valueListenable: textScale,
              builder: (context, scale, _) => MediaQuery.withClampedTextScaling(
                minScaleFactor: scale,
                maxScaleFactor: scale,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
          home: const _BootGate(),
        );
      },
    );
  }
}

class _BootGate extends StatelessWidget {
  const _BootGate();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: bootReady,
      builder: (context, ready, _) {
        if (ready) return const HomeShell();
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 20),
                  const Text(
                    'جارٍ تجهيز التطبيق…',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text('لو استمرت الشاشة دي أكثر من عشر ثوانٍ اضغط إعادة المحاولة'),
                  const SizedBox(height: 20),
                  ValueListenableBuilder<String?>(
                    valueListenable: bootError,
                    builder: (context, error, _) {
                      if (error == null) return const SizedBox.shrink();
                      return _ErrorCard(message: error);
                    },
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => unawaited(bootstrap()),
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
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

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}
