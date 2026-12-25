import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/library_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('رياض الصالحين: الكتاب كامل بأبوابه وبيانات طبعته', () async {
    final book =
        await LibraryRepository.instance.loadBookFromAsset('assets/books/riyad.json');
    expect(book.title, 'رياض الصالحين');
    expect(book.author, contains('النووي'));
    expect(book.deathAh, 676);
    expect(book.edition, contains('الرسالة'));
    expect(book.sections.length, greaterThan(300));
    String bare(String v) => v.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '');
    final titles = book.sections.map((s) => bare(s.title)).join(' ');
    expect(titles, contains('باب الإخلاص'));
    expect(titles, contains('باب التوبة'));
    // النص مش فاضي ومفيهوش وسوم HTML
    expect(book.sections.where((s) => s.text.length > 40).length,
        greaterThan(300));
    expect(book.sections.any((s) => s.text.contains('<span')), isFalse);
  });
}
