import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/dreams_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('كتب تفسير الأحلام محمّلة باسم مؤلفها وسنة وفاته', () async {
    await DreamsRepository.instance.load();
    final books = DreamsRepository.instance.books;
    expect(books.length, 2);
    expect(books[0].author, contains('شاهين'));
    expect(books[0].deathAh, 873);
    expect(books[1].author, contains('النابلسي'));
    expect(books[1].deathAh, 1143);
    expect(books.every((b) => b.sections.length > 50), isTrue);
  });

  test('البحث في الأحلام يتجاهل التشكيل ويلاقي الموضوع', () async {
    await DreamsRepository.instance.load();
    final book = DreamsRepository.instance.books[1];
    final hits = DreamsRepository.instance.search(book, 'ماء');
    expect(hits, isNotEmpty);
    expect(DreamsRepository.instance.search(book, 'زززززز'), isEmpty);
  });
}
