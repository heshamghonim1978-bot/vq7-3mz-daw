import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Dhikr {
  const Dhikr({required this.text, required this.repeat, required this.reference});
  final String text;
  final int repeat;
  final String reference;
}

class DhikrCategory {
  const DhikrCategory({
    required this.id,
    required this.title,
    required this.items,
  });
  final String id;
  final String title;
  final List<Dhikr> items;
}

/// أذكار من «حصن المسلم» للقحطاني، منسوخة من مجموعة بيانات مفتوحة (MIT).
class AdhkarRepository {
  AdhkarRepository._();
  static final AdhkarRepository instance = AdhkarRepository._();

  List<DhikrCategory> _categories = const [];
  bool _loaded = false;

  List<DhikrCategory> get categories => _categories;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/adhkar.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _categories = (data['categories'] as List).cast<Map<String, dynamic>>().map((c) {
      final items = (c['items'] as List).cast<Map<String, dynamic>>().map((i) {
        return Dhikr(
          text: i['text'] as String,
          repeat: (i['count'] as num?)?.toInt() ?? 1,
          reference: (i['ref'] as String?) ?? '',
        );
      }).toList(growable: false);
      return DhikrCategory(
        id: c['id'] as String,
        title: c['title'] as String,
        items: items,
      );
    }).toList(growable: false);
    _loaded = true;
  }

  /// كلمات التسبيح المستخدمة في العدّاد.
  static const tasbihPhrases = <String>[
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللَّهُ أَكْبَرُ',
    'لَا إِلَهَ إِلَّا اللَّهُ',
    'أَسْتَغْفِرُ اللَّهَ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
  ];
}
