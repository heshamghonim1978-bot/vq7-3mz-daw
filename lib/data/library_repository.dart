import 'dart:convert';

import 'package:flutter/services.dart';

import 'adhkar_repository.dart';

/// باب أو فصل داخل كتاب.
class BookSection {
  const BookSection({required this.title, required this.text});

  final String title;
  final String text;
}

/// كتاب في المكتبة: المؤلف وسنة وفاته والطبعة والمصدر.
class LibraryBook {
  const LibraryBook({
    required this.id,
    required this.title,
    required this.author,
    required this.deathAh,
    required this.deathCe,
    required this.edition,
    required this.shelf,
    required this.sections,
  });

  final String id;
  final String title;
  final String author;
  final int deathAh;
  final int deathCe;
  final String edition;
  final String shelf;
  final List<BookSection> sections;

  String get attribution {
    final editionPart = edition.isEmpty ? '' : ' — $edition';
    return '$author (ت ${deathAh}هـ / ${deathCe}م)$editionPart';
  }
}

/// مكتبة الكتب المدمجة.
///
/// الأعمال نفسها ملك عام (مؤلفوها قبل 1350هـ)، والنصوص الرقمية من مدونة
/// islamlab للعلوم الإسلامية (مأخوذة من OpenITI 2025.1.9) برخصة
/// CC BY-NC-SA 4.0: الاستخدام غير التجاري مع ذكر المصدر، والتطبيق مجاني
/// بلا إعلانات ولا مشتريات ولا اشتراك.
class LibraryRepository {
  LibraryRepository._();

  static final LibraryRepository instance = LibraryRepository._();

  static const String sourceNote =
      'النصوص من مدونة islamlab للعلوم الإسلامية (مأخوذة من OpenITI 2025.1.9)، '
      'رخصة CC BY-NC-SA 4.0، والأعمال نفسها ملك عام: توفي مؤلفوها قبل 1350هـ.';

  List<LibraryBook> _books = const [];
  bool _loaded = false;

  List<LibraryBook> get books => _books;
  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/books/library.json');
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    _books = (decoded['books'] as List? ?? const [])
        .whereType<Map>()
        .map((book) {
      final sections = (book['sections'] as List? ?? const [])
          .whereType<Map>()
          .map((s) => BookSection(
                title: (s['title'] ?? '').toString(),
                text: (s['text'] ?? '').toString(),
              ))
          .where((s) => s.text.isNotEmpty)
          .toList(growable: false);
      return LibraryBook(
        id: (book['id'] ?? '').toString(),
        title: (book['title'] ?? '').toString(),
        author: (book['author'] ?? '').toString(),
        deathAh: (book['death_ah'] as num?)?.toInt() ?? 0,
        deathCe: (book['death_ce'] as num?)?.toInt() ?? 0,
        edition: (book['edition'] ?? '').toString(),
        shelf: (book['shelf'] ?? '').toString(),
        sections: sections,
      );
    }).toList(growable: false);
    _loaded = true;
  }

  /// تحميل كتاب واحد من ملف مستقل (زي رياض الصالحين في قسم الحديث) من غير
  /// ما يتحط في قائمة المكتبة.
  Future<LibraryBook> loadBookFromAsset(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final book = (decoded['books'] as List).first as Map;
    final sections = (book['sections'] as List? ?? const [])
        .whereType<Map>()
        .map((s) => BookSection(
              title: (s['title'] ?? '').toString(),
              text: (s['text'] ?? '').toString(),
            ))
        .where((s) => s.text.isNotEmpty)
        .toList(growable: false);
    return LibraryBook(
      id: (book['id'] ?? '').toString(),
      title: (book['title'] ?? '').toString(),
      author: (book['author'] ?? '').toString(),
      deathAh: (book['death_ah'] as num?)?.toInt() ?? 0,
      deathCe: (book['death_ce'] as num?)?.toInt() ?? 0,
      edition: (book['edition'] ?? '').toString(),
      shelf: (book['shelf'] ?? '').toString(),
      sections: sections,
    );
  }

  /// عنوان مقروء للفصل: العنوان الأصلي، ولو فاضي أول كلمات النص.
  static String displayTitle(BookSection section) {
    if (section.title.isNotEmpty) return section.title;
    final flat = section.text.replaceAll('\n', ' ').trim();
    return flat.length <= 70 ? flat : '${flat.substring(0, 70)}…';
  }

  List<BookSection> search(LibraryBook book, String query) {
    final needle = AdhkarRepository.normalizeArabic(query).trim();
    if (needle.isEmpty) return book.sections;
    return book.sections
        .where((s) =>
            AdhkarRepository.normalizeArabic(s.title).contains(needle) ||
            AdhkarRepository.normalizeArabic(s.text).contains(needle))
        .toList(growable: false);
  }
}
