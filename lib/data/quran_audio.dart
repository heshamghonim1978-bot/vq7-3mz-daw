/// التلاوة الصوتية: عبد الباسط عبد الصمد (مرتل)، سورة كاملة في ملف واحد.
/// المصدر: mp3quran.net (خدمة بث عامة للتلاوات)، وتم التحقق من الروابط
/// (HTTP 206 + audio/mpeg) في 21 ديسمبر 2026. الاستخدام التجاري يحتاج إذنًا.
class QuranAudio {
  static const reciterName = 'عبد الباسط عبد الصمد';
  static const reciterStyle = 'مرتل';
  static const sourceName = 'mp3quran.net';
  static const _server = 'https://server8.mp3quran.net/afs';

  static String surahUrl(int surahNumber) {
    final padded = surahNumber.toString().padLeft(3, '0');
    return '$_server/$padded.mp3';
  }
}
