import 'dart:convert';

import 'package:flutter/services.dart';

/// كتاب في فهرس المكتبة: المؤلف ووفاته والطبعة والحجم قبل التحميل.
class CatalogBook {
  const CatalogBook({
    required this.id,
    required this.title,
    required this.author,
    required this.deathAh,
    required this.edition,
    required this.sizeBytes,
    required this.sectionCount,
  });

  final String id;
  final String title;
  final String author;
  final int deathAh;

  /// سطور الطبعة كما هي في سجل المصدر: الناشر، الطبعة، سنة الطبع.
  final List<String> edition;
  final int sizeBytes;
  final int sectionCount;

  String get attribution => '$author (ت $deathAhهـ)';

  String get editionLine => edition.isEmpty ? '' : edition.join(' — ');

  String get sizeLabel => formatBytes(sizeBytes);
}

/// قسم داخل المكتبة: علوم الحديث، الفقه، العقيدة...
class LibraryCategory {
  const LibraryCategory({
    required this.id,
    required this.label,
    required this.books,
  });

  final String id;
  final String label;
  final List<CatalogBook> books;

  int get totalBytes => books.fold(0, (sum, book) => sum + book.sizeBytes);
}

/// فهرس المكتبة: ثمانية أقسام، كل كتاب تحميل مستقل.
///
/// المصدر: المكتبة الشاملة (نسخة ٤) — shamela.ws. النصوص مأخوذة من ملفات
/// صفحات المصدر كما هي، بلا إعادة كتابة ولا إضافة، وكل مؤلف توفي قبل 1350هـ.
class LibraryCatalog {
  LibraryCatalog._();

  static final LibraryCatalog instance = LibraryCatalog._();

  static const String sourceNote =
      'النصوص من المكتبة الشاملة (نسخة ٤) — shamela.ws، منقولة من صفحات المصدر '
      'كما هي بلا إعادة كتابة ولا إضافة، وكل مؤلف توفي قبل 1350هـ. '
      'الطبعة المذكورة على كل كتاب هي المذكورة في سجل المصدر.';

  List<LibraryCategory> _categories = const [];
  final Map<String, CatalogBook> _byId = {};
  bool _loaded = false;

  List<LibraryCategory> get categories => _categories;
  bool get loaded => _loaded;

  int get bookCount =>
      _categories.fold(0, (sum, category) => sum + category.books.length);

  int get totalBytes =>
      _categories.fold(0, (sum, category) => sum + category.totalBytes);

  CatalogBook? byId(String id) => _byId[id];

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/books/library_index.json');
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final categories = <LibraryCategory>[];
    for (final entry in (decoded['categories'] as List? ?? const [])) {
      if (entry is! Map) continue;
      final books = <CatalogBook>[];
      for (final book in (entry['books'] as List? ?? const [])) {
        if (book is! Map) continue;
        final parsed = CatalogBook(
          id: (book['id'] ?? '').toString(),
          title: (book['title'] ?? '').toString(),
          author: (book['author'] ?? '').toString(),
          deathAh: (book['death_ah'] as num?)?.toInt() ?? 0,
          edition: (book['edition'] as List? ?? const [])
              .map((line) => line.toString())
              .where((line) => line.trim().isNotEmpty)
              .toList(growable: false),
          sizeBytes: (book['size'] as num?)?.toInt() ?? 0,
          sectionCount: (book['sections'] as num?)?.toInt() ?? 0,
        );
        if (parsed.id.isEmpty) continue;
        books.add(parsed);
        _byId[parsed.id] = parsed;
      }
      categories.add(LibraryCategory(
        id: (entry['id'] ?? '').toString(),
        label: (entry['label'] ?? '').toString(),
        books: books,
      ));
    }
    _categories = List.unmodifiable(categories);
    _loaded = true;
  }
}

/// حجم مقروء: كيلوبايت تحت الميجا، وميجا فوقها.
String formatBytes(int bytes) {
  if (bytes <= 0) return '0 KB';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
