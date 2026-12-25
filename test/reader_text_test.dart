import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/quran_repository.dart';
import 'package:noor_quran/data/reader_text.dart';
import 'package:noor_quran/data/riwayat_repository.dart';

/// نشيل التشكيل للمقارنة (ترتيب العلامات بيختلف بين المصادر).
String bare(String v) => v.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0653\u0654\u0655]'), '');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('اختيار النص: حفص من المصحف، وورش من نص ورش بخطه', () async {
    await QuranRepository.instance.load();
    await RiwayatRepository.instance.load();
    final fatiha = QuranRepository.instance.surah(1);

    // حفص: نص المصحف الأصلي
    expect(ReaderText.ayahCount('hafs', fatiha), 7);
    expect(bare(ReaderText.ayah('hafs', fatiha, 1)), contains('ٱلله'));
    expect(ReaderText.fontFamily('hafs'), isNot('UthmanicWarsh'));

    // ورش: نص ورش من المجموعة، بخط ورش
    expect(ReaderText.ayahCount('warsh', fatiha), 7);
    final warsh = ReaderText.ayah('warsh', fatiha, 1);
    expect(warsh.trim().isEmpty, isFalse);
    expect(warsh, isNot(ReaderText.ayah('hafs', fatiha, 1)));
    expect(ReaderText.fontFamily('warsh'), 'UthmanicWarsh');
    expect(ReaderText.fontFamily('qalun'), 'UthmanicQalun');
    expect(ReaderText.fontFamily('duri'), 'UthmanicDuri');

    // عدد الآيات بيختلف بين الروايات في سور معينة (المدني الأول/الأخير)
    final baqara = QuranRepository.instance.surah(2);
    expect(ReaderText.ayahCount('hafs', baqara), 286);
    expect(ReaderText.ayahCount('duri', baqara), isNotNull);

    // رقم خارج السورة بيرجع فاضي مش استثناء
    expect(ReaderText.ayah('warsh', fatiha, 99), '');
  });

  test('أسماء الروايات للعرض', () {
    expect(ReaderText.label('hafs'), 'حفص عن عاصم');
    expect(ReaderText.label('warsh'), 'ورش عن نافع');
    expect(ReaderText.label('qalun'), 'قالون عن نافع');
    expect(ReaderText.label('duri'), 'الدوري عن أبي عمرو');
  });
}
