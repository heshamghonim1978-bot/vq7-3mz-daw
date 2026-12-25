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

  test('المكتبة: البحث في بلوغ المرام يلاقي كلمة ويرجع فاضي لغيرها', () async {
    await LibraryRepository.instance.load();
    final bulugh =
        LibraryRepository.instance.books.firstWhere((b) => b.id == 'bulugh');
    expect(bulugh.sections.length, 1881);
    expect(LibraryRepository.instance.search(bulugh, 'الصلاة'), isNotEmpty);
    expect(LibraryRepository.instance.search(bulugh, 'ززززززز'), isEmpty);
  });
}
