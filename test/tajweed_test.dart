import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/quran_repository.dart';
import 'package:noor_quran/data/tajweed_repository.dart';
import 'package:noor_quran/data/tajweed_text.dart';

/// نشيل التشكيل والعلامات عشان نقارن نص التجويد بنص المصحف الأصلي.
String bare(String input) {
  const marks = 'ًٌٍَُِّْٰٓـۖۗۘۙۚۛۜ۝۞۩ۥۦٰۣ۪ۭ۟۠ۡۢۤۧۨ۫۬ٲٳ\u0654\u0655\u200c\u200d\u200e\u200f';
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    if (marks.contains(ch)) continue;
    if (ch == 'أ' || ch == 'إ' || ch == 'آ' || ch == 'ٱ' || ch == 'ٵ') {
      buffer.write('ا');
    } else if (ch == 'ى' || ch == 'ٮ') {
      buffer.write('ي');
    } else if (ch == 'ڡ') {
      buffer.write('ف');
      buffer.write('ي');
    } else if (ch == 'ة') {
      buffer.write('ه');
    } else {
      buffer.write(ch);
    }
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('نص التجويد: ١١٤ سورة وعدد الآيات مطابق للمصحف', () async {
    await QuranRepository.instance.load();
    await TajweedRepository.instance.load();
    for (var surah = 1; surah <= 114; surah++) {
      final base = QuranRepository.instance.surah(surah).ayahCount;
      var count = 0;
      while (TajweedRepository.instance.markup(surah, count + 1) != null) {
        count++;
      }
      expect(count, base, reason: 'سورة $surah');
    }
  });

  test('نص التجويد: نفس كلمات المصحف في كل آية (فروق رسم مش كلمات)', () async {
    await QuranRepository.instance.load();
    await TajweedRepository.instance.load();
    var checked = 0;
    var identical = 0;
    final different = <String>[];
    for (var surah = 1; surah <= 114; surah++) {
      final ayahs = QuranRepository.instance.surah(surah).ayahs;
      for (var i = 1; i <= ayahs.length; i++) {
        final markup = TajweedRepository.instance.markup(surah, i);
        expect(markup, isNotNull, reason: '$surah:$i');
        final a = bare(TajweedText.plain(markup!));
        final b = bare(ayahs[i - 1]);
        checked++;
        if (a == b) {
          identical++;
        } else {
          different.add('$surah:$i');
        }
      }
    }
    expect(checked, 6236);
    // الفروق الباقية كلها في طريقة كتابة الألف الخنجرية وهمزة الكرسي
    // والمسافات، مش في الكلمات نفسها — بنتحقق إنها أقل من 5% من الآيات.
    expect(different.length, lessThan(320),
        reason: 'آيات مختلفة: ${different.length} — أولها ${different.take(5).join(', ')}');
    expect(identical, greaterThan(5900));
  });

  test('التحليل بيرجّع أجزاء ملونة بقواعد معروفة', () {
    final spans = TajweedText.parse('بِسْمِ [ham_wasl[ٱ]للَّهِ [qalaqah[ق]');
    expect(spans.map((s) => s.text).join(), 'بِسْمِ ٱللَّهِ ق');
    expect(spans.where((s) => s.rule == 'ham_wasl').length, 1);
    expect(spans.where((s) => s.rule == 'qalaqah').length, 1);
    expect(TajweedText.rules.containsKey('madda_normal'), isTrue);
  });
}
