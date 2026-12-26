import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/adhkar_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('أقسام الأدعية: القرآنية وأبواب الفضل والرقية', () async {
    await AdhkarRepository.instance.load();
    final repo = AdhkarRepository.instance;
    final groups = repo.groups;
    expect(groups, contains('الأدعية القرآنية'));
    expect(groups, contains('أدعية نبوية'));
    expect(groups, contains('أذكار متفرقة'));
    expect(groups, contains('فضل الذكر'));
    expect(groups, contains('فضل الاستغفار'));
    expect(groups, contains('فضل القرآن'));
    expect(groups, contains('فضل السور'));
    expect(groups, contains('الرقية الشرعية'));
    expect(groups, contains('أسماء الله الحسنى'));
    expect(groups, contains('أدعية الأنبياء'));
  });

  test('الأدعية القرآنية: كل آية بسورتها ورقمها وقاعدة الاختيار مكتوبة', () async {
    await AdhkarRepository.instance.load();
    final chapter = AdhkarRepository.instance.chapters
        .firstWhere((c) => c.group == 'الأدعية القرآنية');
    expect(chapter.items.length, 231);
    expect(chapter.note, contains('قاعدة الاختيار'));
    for (final item in chapter.items) {
      expect(item.reference, contains('الآية'));
      expect(item.text.trim(), isNotEmpty);
    }
  });

  test('أبواب الفضل: من رياض الصالحين وكل حديث برقمه', () async {
    await AdhkarRepository.instance.load();
    for (final group in ['فضل الذكر', 'فضل الاستغفار', 'فضل القرآن', 'فضل السور']) {
      final chapter = AdhkarRepository.instance.chapters
          .firstWhere((c) => c.group == group);
      expect(chapter.items, isNotEmpty, reason: group);
      for (final item in chapter.items) {
        expect(item.reference, contains('رياض الصالحين'), reason: group);
      }
    }
  });

  test('أسماء الله الحسنى: رواية الترمذي بنصها وملاحظة الإسناد والخلاف', () async {
    await AdhkarRepository.instance.load();
    final chapter = AdhkarRepository.instance.chapters
        .firstWhere((c) => c.group == 'أسماء الله الحسنى');
    expect(chapter.items.length, 99); // نص الرواية + 98 اسمًا كما وردت
    expect(chapter.items.first.text, contains('تِسْعَةً وَتِسْعِينَ اسْمًا'));
    expect(chapter.items.first.reference, contains('3507'));
    expect(chapter.note, contains('الألباني'));
    expect(chapter.note, contains('مختلفون'));
    for (final item in chapter.items.skip(1)) {
      expect(item.text.trim(), isNotEmpty);
      expect(item.reference, contains('الترمذي'));
    }
  });

  test('أدعية الأنبياء: كل آية دعاء نبي برقمها', () async {
    await AdhkarRepository.instance.load();
    final chapter = AdhkarRepository.instance.chapters
        .firstWhere((c) => c.group == 'أدعية الأنبياء');
    expect(chapter.items.length, 32);
    for (final item in chapter.items) {
      expect(item.reference, contains('الآية'));
      expect(item.text.trim(), isNotEmpty);
    }
  });
}
