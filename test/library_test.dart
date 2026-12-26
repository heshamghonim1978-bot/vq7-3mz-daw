import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/library_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('المكتبة: خمسة كتب، كلهم مؤلفوهم قبل 1350هـ', () async {
    await LibraryRepository.instance.load();
    final books = LibraryRepository.instance.books;
    expect(books.length, 5);
    expect(books.every((b) => b.deathAh > 0 && b.deathAh < 1350), isTrue);
    expect(books.every((b) => b.sections.isNotEmpty), isTrue);
    expect(books.map((b) => b.title).join(' '), contains('بلوغ المرام'));
    expect(books.map((b) => b.title).join(' '), contains('الطحاوية'));
  });

  test('المكتبة: عناوين بلوغ المرام أبواب الكتاب المطبوعة لا أرقامًا', () async {
    await LibraryRepository.instance.load();
    final bulugh =
        LibraryRepository.instance.books.firstWhere((b) => b.id == 'bulugh');
    expect(bulugh.sections.length, greaterThan(90));
    final titles = bulugh.sections.map((s) => s.title.trim()).toList();
    // لا صفّ رقم ولا صفّ علامة صفحة
    expect(titles.where((t) => RegExp(r'^\d{1,5}$').hasMatch(t)), isEmpty);
    expect(titles.where((t) => t.contains('[ص')), isEmpty);
    // عناوين الأبواب والكتب كما في المطبوع
    expect(titles.where((t) => t.startsWith('بَابُ')).length, greaterThan(80));
    expect(titles.where((t) => t.startsWith('كِتَابُ')).length, greaterThan(3));
    // علامة الصفحة داخل النص لا كصفّ
    expect(bulugh.sections.any((s) => s.text.contains('[ص:')), isTrue);
    expect(LibraryRepository.instance.search(bulugh, 'الصلاة'), isNotEmpty);
    expect(LibraryRepository.instance.search(bulugh, 'ززززززز'), isEmpty);
  });

  test('المكتبة: كل كتاب مدمج بلا عناوين أرقام أو علامات صفحات', () async {
    await LibraryRepository.instance.load();
    for (final book in LibraryRepository.instance.books) {
      for (final s in book.sections) {
        final t = s.title.trim();
        expect(RegExp(r'^\d{1,5}$').hasMatch(t), isFalse,
            reason: '${book.title}: عنوان رقمي «$t»');
        expect(t.contains('[ص'), isFalse,
            reason: '${book.title}: علامة صفحة كعنوان «$t»');
      }
    }
  });
}
