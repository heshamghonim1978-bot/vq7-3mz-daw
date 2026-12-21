import 'package:flutter/material.dart';

import '../data/adhkar_repository.dart';
import '../data/quran_repository.dart';
import 'adhkar_screen.dart';
import 'prayer_screen.dart';
import 'quran_screen.dart';
import 'radio_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _warmUp();
  }

  Future<void> _warmUp() async {
    await Future.wait([
      QuranRepository.instance.load(),
      AdhkarRepository.instance.load(),
    ]);
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('جارٍ تجهيز المصحف والأذكار…'),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          RadioScreen(),
          QuranScreen(),
          AdhkarScreen(),
          PrayerScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.radio_outlined),
            selectedIcon: Icon(Icons.radio),
            label: 'الإذاعات',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'المصحف',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: 'الأذكار',
          ),
          NavigationDestination(
            icon: Icon(Icons.mosque_outlined),
            selectedIcon: Icon(Icons.mosque),
            label: 'المواقيت',
          ),
        ],
      ),
    );
  }
}
