import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Dhikr {
  const Dhikr({required this.text, required this.repeat, required this.reference});
  final String text;
  final int repeat;
  final String reference;
}

enum DhikrSection { athkar, dua }

class DhikrChapter {
  const DhikrChapter({
    required this.id,
    required this.title,
    required this.section,
    required this.items,
    this.group = '',
    this.note = '',
  });
  final int id;
  final String title;
  final DhikrSection section;
  final List<Dhikr> items;

  /// القسم اللي الباب بيظهر تحته: الأدعية القرآنية، أدعية نبوية، فضل الذكر...
  final String group;

  /// شرح المصدر وقاعدة الاختيار، بيتعرض فوق الباب.
  final String note;

  int get count => items.length;
}

/// أذكار وأدعية «حصن المسلم» للقحطاني — ١٣٢ بابًا و٢٦٧ ذكرًا/دعاء،
/// بنفس أسماء الأبواب ونصوصها من المصدر بدون إضافة أو إعادة صياغة.
class AdhkarRepository {
  AdhkarRepository._();
  static final AdhkarRepository instance = AdhkarRepository._();

  List<DhikrChapter> _chapters = const [];
  bool _loaded = false;
  String source = '';

  List<DhikrChapter> get chapters => _chapters;

  /// توافق مع الشاشات القديمة التي كانت تسمّيها أقسامًا.
  List<DhikrChapter> get categories => _chapters;

  List<DhikrChapter> get athkarChapters =>
      _chapters.where((c) => c.section == DhikrSection.athkar).toList(growable: false);

  List<DhikrChapter> get duaChapters =>
      _chapters.where((c) => c.section == DhikrSection.dua).toList(growable: false);

  int get totalItems =>
      _chapters.fold(0, (sum, chapter) => sum + chapter.items.length);

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/adhkar/hisn.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    source = (data['source'] as String?) ?? '';
    _chapters = (data['chapters'] as List)
        .cast<Map<String, dynamic>>()
        .map((c) => DhikrChapter(
              id: (c['id'] as num).toInt(),
              title: c['title'] as String,
              section: c['section'] == 'dua' ? DhikrSection.dua : DhikrSection.athkar,
              group: (c['group'] as String?) ??
                  ((c['section'] == 'dua') ? 'أدعية نبوية' : 'أذكار متفرقة'),
              note: (c['note'] as String?) ?? '',
              items: (c['items'] as List).cast<Map<String, dynamic>>().map((i) {
                return Dhikr(
                  text: i['text'] as String,
                  repeat: (i['count'] as num?)?.toInt() ?? 1,
                  reference: (i['reference'] ?? i['ref'] ?? '') as String,
                );
              }).toList(growable: false),
            ))
        .toList(growable: false);
    // الأبواب اللي مصدرها غير حصن المسلم: الأدعية القرآنية وأبواب الفضل.
    try {
      final extraRaw = await rootBundle.loadString('assets/adhkar/duas.json');
      final extra = jsonDecode(extraRaw) as Map<String, dynamic>;
      final more = (extra['chapters'] as List)
          .cast<Map<String, dynamic>>()
          .map((c) => DhikrChapter(
                id: (c['id'] as num).toInt(),
                title: c['title'] as String,
                section: c['section'] == 'dua'
                    ? DhikrSection.dua
                    : DhikrSection.athkar,
                group: (c['group'] as String?) ?? '',
                note: (c['note'] as String?) ?? '',
                items: (c['items'] as List)
                    .cast<Map<String, dynamic>>()
                    .map((i) => Dhikr(
                          text: i['text'] as String,
                          repeat: (i['count'] as num?)?.toInt() ?? 1,
                          reference: (i['reference'] ?? i['ref'] ?? '') as String,
                        ))
                    .toList(growable: false),
              ))
          .toList(growable: false);
      _chapters = [..._chapters, ...more];
    } catch (_) {
      // لو الملف مش موجود، حصن المسلم لوحده يكفي.
    }
    // أبواب الرقية اللي في حصن المسلم بتتجمع تحت قسم الرقية الشرعية.
    const ruqyaIds = {48, 125, 128};
    _chapters = _chapters
        .map((c) => ruqyaIds.contains(c.id)
            ? DhikrChapter(
                id: c.id,
                title: c.title,
                section: c.section,
                items: c.items,
                group: 'الرقية الشرعية',
                note: c.note,
              )
            : c)
        .toList(growable: false);
    _loaded = true;
  }

  /// أقسام الأذكار بترتيب ظهورها.
  List<String> get groups {
    final seen = <String>[];
    for (final chapter in _chapters) {
      if (chapter.group.isNotEmpty && !seen.contains(chapter.group)) {
        seen.add(chapter.group);
      }
    }
    return seen;
  }

  /// بحث يتجاهل التشكيل ويوحّد الحروف (زي بحث القرآن).
  List<DhikrChapter> search(String query) {
    final needle = normalizeArabic(query);
    if (needle.isEmpty) return const [];
    return _chapters.where((chapter) {
      if (normalizeArabic(chapter.title).contains(needle)) return true;
      for (final item in chapter.items) {
        if (normalizeArabic(item.text).contains(needle)) return true;
      }
      return false;
    }).toList(growable: false);
  }

  DhikrChapter? byId(int id) {
    for (final chapter in _chapters) {
      if (chapter.id == id) return chapter;
    }
    return null;
  }

  static String normalizeArabic(String input) {
    var text = input;
    text = text.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
    text = text.replaceAll('أ', 'ا').replaceAll('إ', 'ا').replaceAll('آ', 'ا');
    text = text.replaceAll('ى', 'ي').replaceAll('ة', 'ه').replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
    text = text.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), ' ');
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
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
