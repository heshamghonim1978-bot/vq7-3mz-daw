import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/adhkar_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('الأقسام: أبواب حصن المسلم متسلسلة بلا تقسيم مصطنع', () async {
    await AdhkarRepository.instance.load();
    final repo = AdhkarRepository.instance;
    final groups = repo.groups;
    // الأقسام التي كانت تقطع تسلسل الكتاب اختفت.
    expect(groups, isNot(contains('أدعية نبوية')));
    expect(groups, isNot(contains('أذكار متفرقة')));
    expect(groups, isNot(contains('الرقية الشرعية')));
    // الأبواب المضافة من مصادر أخرى تبقى بأسمائها بعد حصن المسلم.
    expect(
        groups,
        containsAll([
          'الأدعية القرآنية',
          'فضل القرآن',
          'فضل الذكر',
          'فضل الاستغفار',
          'فضل السور',
          'أسماء الله الحسنى',
          'أدعية الأنبياء',
        ]));
  });

  test('ترتيب حصن المسلم وأرقام أبوابه على ترتيب المطبوع', () async {
    await AdhkarRepository.instance.load();
    final chapters = AdhkarRepository.instance.chapters;
    expect(chapters.length, 139);
    final hisn = chapters.take(132).toList();
    // ترتيب المطبوع: الاستيقاظ أولًا، ثم لبس الثوب، والصلاة على النبي في مواضعها.
    String n(String t) => AdhkarRepository.normalizeArabic(t);
    expect(n(hisn[0].title), contains(n('الاستيقاظ من النوم')));
    expect(n(hisn[1].title), contains(n('لبس الثوب')));
    expect(n(hisn[26].title), contains(n('الصباح والمساء')));
    expect(n(hisn[27].title), contains(n('أذكار النوم')));
    // أبواب الرقية في مواضعها لا مسحوبة إلى قسم مستقل.
    expect(n(hisn[47].title), contains(n('يعوذ به الأولاد')));
    expect(hisn[47].group, isEmpty);
    // الأرقام متصلة ١..١٣٢ بلا فجوة ولا تكرار.
    for (var i = 0; i < hisn.length; i++) {
      expect(hisn[i].id, i + 1, reason: 'رقم الباب ${i + 1}');
    }
    // الأبواب المضافة بعد الـ١٣٢، لا بينها.
    expect(chapters[132].group, 'الأدعية القرآنية');
    expect(chapters.sublist(0, 132).every((c) => c.group.isEmpty), isTrue);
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
