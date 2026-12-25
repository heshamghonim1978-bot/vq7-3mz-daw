import 'dart:convert';

import 'package:flutter/services.dart';

import 'adhkar_repository.dart';

/// قسم من كتاب تفسير أحلام: عنوان الموضوع ونصه.
class DreamSection {
  const DreamSection({required this.title, required this.text});

  final String title;
  final String text;
}

/// كتاب تفسير أحلام ببياناته: المؤلف وسنة الوفاة والطبعة والمصدر.
class DreamBook {
  const DreamBook({
    required this.id,
    required this.title,
    required this.author,
    required this.deathAh,
    required this.deathCe,
    required this.edition,
    required this.sections,
  });

  final String id;
  final String title;
  final String author;
  final int deathAh;
  final int deathCe;
  final String edition;
  final List<DreamSection> sections;

  String get attribution {
    final editionPart = edition.isEmpty ? '' : ' — $edition';
    return '$author (ت ${deathAh}هـ / $deathCeم)$editionPart';
  }
}

/// كتب تفسير الأحلام المدمجة في التطبيق.
///
/// الأعمال نفسها ملك عام (مؤلفوها قبل 1350هـ)، والنصوص الرقمية من مدونة
/// islamlab للعلوم الإسلامية (مأخوذة من OpenITI 2025.1.9) برخصة
/// CC BY-NC-SA 4.0، وده اللي بيسمح بتضمينها في تطبيق مجاني بلا إعلانات
/// ولا مشتريات مع ذكر المصدر.
class DreamsRepository {
  DreamsRepository._();

  static final DreamsRepository instance = DreamsRepository._();

  static const String sourceNote =
      'النصوص من مدونة islamlab للعلوم الإسلامية (مأخوذة من OpenITI 2025.1.9)، '
      'رخصة CC BY-NC-SA 4.0، والأعمال نفسها ملك عام: توفي مؤلفوها قبل 1350هـ.';

  List<DreamBook> _books = const [];
  bool _loaded = false;

  List<DreamBook> get books => _books;
  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/books/dreams.json');
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final list = (decoded['books'] as List? ?? const [])
        .whereType<Map>()
        .map((book) {
      final sections = (book['sections'] as List? ?? const [])
          .whereType<Map>()
          .map((s) => DreamSection(
                title: (s['title'] ?? '').toString(),
                text: (s['text'] ?? '').toString(),
              ))
          .where((s) => s.text.isNotEmpty)
          .toList(growable: false);
      return DreamBook(
        id: (book['id'] ?? '').toString(),
        title: (book['title'] ?? '').toString(),
        author: (book['author'] ?? '').toString(),
        deathAh: (book['death_ah'] as num?)?.toInt() ?? 0,
        deathCe: (book['death_ce'] as num?)?.toInt() ?? 0,
        edition: (book['edition'] ?? '').toString(),
        sections: sections,
      );
    }).toList(growable: false);
    _books = list;
    _loaded = true;
  }

  /// بحث في عناوين المواضيع ونصوصها، بيتجاهل التشكيل وصور الألف.
  List<DreamSection> search(DreamBook book, String query) {
    final needle = AdhkarRepository.normalizeArabic(query).trim();
    if (needle.isEmpty) return book.sections;
    return book.sections
        .where((s) =>
            AdhkarRepository.normalizeArabic(s.title).contains(needle) ||
            AdhkarRepository.normalizeArabic(s.text).contains(needle))
        .toList(growable: false);
  }
}
