import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/adhkar_repository.dart';
import '../data/quran_repository.dart';
import '../services/connectivity_service.dart';
import '../services/tasbih_bridge.dart';
import '../widgets/app_icons.dart';
import '../widgets/offline_banner.dart';
import '../widgets/mini_player.dart';
import 'adhkar_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'quran_screen.dart';
import 'radio_screen.dart';
import 'tasbih_screen.dart';
import '../core/nav.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _ready = false;
  String? _error;
  final ConnectivityService _connectivity = ConnectivityService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectivity.start();
    _warmUp();
    unawaited(_openTasbihIfAsked());
    homeTabRequest.addListener(_onHomeRequested);
  }

  /// أي شاشة داخل قسم تطلب الرجوع للرئيسية: نختار تبويب الرئيسية.
  void _onHomeRequested() {
    if (!mounted || _index == 0) return;
    setState(() => _index = 0);
  }

  @override
  void dispose() {
    homeTabRequest.removeListener(_onHomeRequested);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _connectivity.start();
      _connectivity.check();
      unawaited(_openTasbihIfAsked());
    } else if (state == AppLifecycleState.paused) {
      _connectivity.stop();
    }
  }

  /// لو التطبيق اتفتح من أداة المسبحة على الشاشة الرئيسية نفتح شاشة المسبحة.
  Future<void> _openTasbihIfAsked() async {
    if (!await TasbihBridge.takePendingOpen()) return;
    if (!mounted) return;
    Navigator.of(context).push(
      noorRoute<void>(const TasbihScreen()),
    );
  }

  Future<void> _warmUp() async {
    setState(() {
      _error = null;
      _ready = false;
    });
    try {
      await Future.wait([
        QuranRepository.instance.load(),
        AdhkarRepository.instance.load(),
      ]).timeout(const Duration(seconds: 25));
      if (mounted) setState(() => _ready = true);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 42),
                const SizedBox(height: 16),
                const Text('تعذّر تحميل المحتوى',
                    style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: AppText.ui)),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _warmUp,
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة المحاولة',
                      style: TextStyle(fontFamily: AppText.ui)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (!_ready) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppPalette.gold),
              SizedBox(height: 16),
              Text('جارٍ تجهيز المصحف والأذكار…',
                  style: TextStyle(fontFamily: AppText.ui)),
            ],
          ),
        ),
      );
    }
    // الرجوع من أي تبويب غير الرئيسية يرجع للرئيسية، والتطبيق يُغلق فقط من
    // الرئيسية نفسها.
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        body: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  HomeScreen(
                      onSelectTab: (value) => setState(() => _index = value)),
                  const QuranScreen(),
                  const RadioScreen(),
                  const AdhkarScreen(),
                  const MoreScreen(),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MiniPlayerBar(onOpen: () => FullPlayerSheet.show(context)),
            NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              destinations: [
                NavigationDestination(
                  icon: AppIcon(AppIcons.home,
                      size: 24,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  selectedIcon: AppIcon(AppIcons.home,
                      size: 24, color: Theme.of(context).colorScheme.primary),
                  label: 'الرئيسية',
                ),
                NavigationDestination(
                  icon: AppIcon(AppIcons.quran,
                      size: 24,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  selectedIcon: AppIcon(AppIcons.quran,
                      size: 24, color: Theme.of(context).colorScheme.primary),
                  label: 'المصحف',
                ),
                NavigationDestination(
                  icon: AppIcon(AppIcons.radio,
                      size: 24,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  selectedIcon: AppIcon(AppIcons.radio,
                      size: 24, color: Theme.of(context).colorScheme.primary),
                  label: 'الإذاعات',
                ),
                NavigationDestination(
                  icon: AppIcon(AppIcons.adhkar,
                      size: 24,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  selectedIcon: AppIcon(AppIcons.adhkar,
                      size: 24, color: Theme.of(context).colorScheme.primary),
                  label: 'الأذكار',
                ),
                NavigationDestination(
                  icon: AppIcon(AppIcons.more,
                      size: 24,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  selectedIcon: AppIcon(AppIcons.more,
                      size: 24, color: Theme.of(context).colorScheme.primary),
                  label: 'المزيد',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
