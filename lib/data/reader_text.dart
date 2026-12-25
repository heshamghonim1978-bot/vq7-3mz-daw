import '../core/design.dart';
import 'quran_repository.dart';
import 'riwayat_repository.dart';

/// اختيار نص القراءة حسب الرواية.
///
/// حفص = نص المصحف الأصلي في التطبيق (Tanzil). ورش وقالون والدوري = نصوص
/// مجموعة quran-ws كما هي، بخط كل رواية، من غير أي تعديل على الكلمات.
class ReaderText {
  ReaderText._();

  static const String hafs = 'hafs';

  static String fontFamily(String riwayaId) {
    if (riwayaId == hafs) return AppText.quran;
    for (final entry in RiwayatRepository.available) {
      if (entry.id == riwayaId) return entry.fontFamily;
    }
    return AppText.quran;
  }

  static String label(String riwayaId) {
    if (riwayaId == hafs) return 'حفص عن عاصم';
    for (final entry in RiwayatRepository.available) {
      if (entry.id == riwayaId) return entry.label;
    }
    return 'حفص عن عاصم';
  }

  /// عدد آيات السورة في الرواية المختارة.
  static int ayahCount(String riwayaId, Surah surah) {
    if (riwayaId == hafs) return surah.ayahCount;
    final riwaya = RiwayatRepository.instance.byId(riwayaId);
    if (riwaya == null) return surah.ayahCount;
    return riwaya.ayahsOf(surah.number).length;
  }

  /// نص الآية في الرواية المختارة، و'' لو الرقم خارج السورة.
  static String ayah(String riwayaId, Surah surah, int ayahNumber) {
    if (riwayaId == hafs) {
      if (ayahNumber < 1 || ayahNumber > surah.ayahCount) return '';
      return surah.ayahs[ayahNumber - 1];
    }
    final riwaya = RiwayatRepository.instance.byId(riwayaId);
    if (riwaya == null) {
      if (ayahNumber < 1 || ayahNumber > surah.ayahCount) return '';
      return surah.ayahs[ayahNumber - 1];
    }
    final list = riwaya.ayahsOf(surah.number);
    if (ayahNumber < 1 || ayahNumber > list.length) return '';
    return list[ayahNumber - 1];
  }
}
