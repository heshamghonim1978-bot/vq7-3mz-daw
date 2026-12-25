/// تلاوة آية-بآية لميزة الحفظ.
///
/// المصدر: everyayah.com — نفس القرّاء الموجودين في التطبيق عبر mp3quran،
/// لكن بملف لكل آية (mp3quran بيقدّم السورة كاملة في ملف واحد).
/// تم التحقق من الروابط (HTTP 206 + audio/mpeg) في 25 ديسمبر 2026.
class AyahAudio {
  static const sourceName = 'everyayah.com';
  static const _base = 'https://everyayah.com/data';

  /// القرّاء المتاحون للحفظ: الاسم المعروض ومجلد الملفات على everyayah.
  static const reciters = <String, String>{
    'عبد الباسط عبد الصمد (مرتل)': 'Abdul_Basit_Murattal_64kbps',
    'مشاري العفاسي': 'Alafasy_64kbps',
    'محمود خليل الحصري': 'Husary_64kbps',
  };

  static const defaultReciter = 'عبد الباسط عبد الصمد (مرتل)';

  /// رابط تلاوة آية واحدة. أرقام السورة والآية بثلاث خانات (001001).
  static String url({
    required String reciter,
    required int surah,
    required int ayah,
  }) {
    final folder = reciters[reciter] ?? reciters[defaultReciter]!;
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return '$_base/$folder/$s$a.mp3';
  }
}
