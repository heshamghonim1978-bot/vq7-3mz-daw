import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/library_catalog.dart';
import 'package:noor_quran/data/library_repository.dart';
import 'package:noor_quran/screens/book_reader_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('فهرس المكتبة: ثمانية أقسام و84 كتابًا', () async {
    await LibraryCatalog.instance.load();
    final catalog = LibraryCatalog.instance;
    expect(catalog.categories.length, 8);
    expect(catalog.bookCount, 84);
    expect(catalog.categories.map((c) => c.label).join(' '),
        contains('الفقه'));
    expect(catalog.categories.map((c) => c.label).join(' '), contains('العقيدة'));
    expect(catalog.categories.map((c) => c.label).join(' '),
        contains('السيرة'));
    expect(catalog.categories.map((c) => c.label).join(' '), contains('اللغة'));
  });

  test('كل كتاب: مؤلفه ووفاته وطبعته وحجمه قبل التحميل', () async {
    await LibraryCatalog.instance.load();
    for (final category in LibraryCatalog.instance.categories) {
      expect(category.books, isNotEmpty, reason: category.label);
      for (final book in category.books) {
        expect(book.title.trim(), isNotEmpty);
        expect(book.author.trim(), isNotEmpty, reason: book.title);
        expect(book.deathAh, greaterThan(0), reason: book.title);
        expect(book.deathAh, lessThan(1350), reason: book.title);
        expect(book.edition, isNotEmpty, reason: book.title);
        expect(book.sizeBytes, greaterThan(0), reason: book.title);
        expect(book.sectionCount, greaterThan(0), reason: book.title);
      }
    }
  });

  test('المكتبة منفصلة عن التفسير: مفيش كتب تفسير جواها', () async {
    await LibraryCatalog.instance.load();
    final titles = LibraryCatalog.instance.categories
        .expand((c) => c.books)
        .map((b) => b.title)
        .toList();
    // كتب التفسير نفسها مكانها قسم التفسير، والحديث قسمه، مفيش نقل للمكتبة.
    for (final banned in [
      'الكشاف',
      'مفاتيح الغيب',
      'أنوار التنزيل',
      'البحر المحيط',
      'الدر المنثور',
      'زاد المسير',
      'روح المعاني',
      'تفسير ابن كثير',
      'الجامع لأحكام القرآن',
      'جامع البيان',
      'صحيح البخاري',
      'صحيح مسلم',
    ]) {
      expect(titles.where((t) => t.contains(banned)).isEmpty, isTrue,
          reason: banned);
    }
  });

  test('الحجم: كيلو وميجا', () {
    expect(formatBytes(0), '0 KB');
    expect(formatBytes(21 * 1024), '21 KB');
    expect(formatBytes(450071), '440 KB');
    expect(formatBytes(11 * 1024 * 1024), '11.0 MB');
  });

  test('البحث في أبواب الكتاب', () {
    const sections = [
      BookSection(title: 'باب الطهارة', text: 'المياه ثلاثة'),
      BookSection(title: 'باب الصلاة', text: 'الصلوات خمس'),
      BookSection(title: '', text: 'مقدمة قصيرة'),
    ];
    expect(searchSections(sections, '').length, 3);
    expect(searchSections(sections, 'الصلاة').single.title, 'باب الصلاة');
    expect(searchSections(sections, 'خمس').single.title, 'باب الصلاة');
    expect(searchSections(sections, 'زززز').isEmpty, isTrue);
    expect(readerSectionTitle(sections[2]), 'مقدمة قصيرة');
  });
}
