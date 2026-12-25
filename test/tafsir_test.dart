import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/quran_repository.dart';
import 'package:noor_quran/data/tafsir_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('تفسير الجلالين: مربوط بالسورة والآية صح', () async {
    await QuranRepository.instance.load();
    await TafsirRepository.instance.load();
    final t11 = TafsirRepository.instance.forAyah(1, 1);
    expect(t11, isNotNull);
    expect(t11, contains('سُورَة الفاتِحَة'));
    final t21 = TafsirRepository.instance.forAyah(2, 1);
    expect(t21, contains('البَقَرَة'));
    final t22 = TafsirRepository.instance.forAyah(2, 2);
    expect(t22, contains('ذَلِك'));
    // الآية ٢٥٥ (آية الكرسي) لازم يكون لها تفسير
    expect(TafsirRepository.instance.forAyah(2, 255), isNotNull);
    // رقم خارج النطاق
    expect(TafsirRepository.instance.forAyah(1, 99), isNull);
  });

  test('التغطية: أغلب الآيات لها تفسير، والناقص من المصدر نفسه', () async {
    await TafsirRepository.instance.load();
    var present = 0;
    for (var s = 1; s <= 114; s++) {
      for (var a = 1; a <= 300; a++) {
        final t = TafsirRepository.instance.forAyah(s, a);
        if (t == null) {
          if (a > 7 && s == 1) break;
        }
      }
    }
    // عدّ سريع على مستوى السور
    for (var s = 1; s <= 114; s++) {
      final count = QuranRepository.instance.surah(s).ayahCount;
      for (var a = 1; a <= count; a++) {
        if (TafsirRepository.instance.forAyah(s, a) != null) present++;
      }
    }
    // المصدر فيه 6010 مدخل من 6236
    expect(present, 6010);
  });
}
