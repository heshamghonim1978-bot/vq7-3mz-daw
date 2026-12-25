import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/ayah_audio.dart';
import 'package:noor_quran/services/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('تلاوة الآيات للحفظ', () {
    test('الرابط مبني بأرقام بثلاث خانات', () {
      expect(
        AyahAudio.url(reciter: AyahAudio.defaultReciter, surah: 1, ayah: 1),
        'https://everyayah.com/data/Abdul_Basit_Murattal_64kbps/001001.mp3',
      );
      expect(
        AyahAudio.url(reciter: 'مشاري العفاسي', surah: 2, ayah: 255),
        'https://everyayah.com/data/Alafasy_64kbps/002255.mp3',
      );
      expect(
        AyahAudio.url(reciter: 'محمود خليل الحصري', surah: 114, ayah: 6),
        'https://everyayah.com/data/Husary_64kbps/114006.mp3',
      );
    });

    test('كل القرّاء لهم مجلد معروف والقارئ الافتراضي موجود', () {
      expect(AyahAudio.reciters.containsKey(AyahAudio.defaultReciter), isTrue);
      for (final folder in AyahAudio.reciters.values) {
        expect(folder.trim(), isNotEmpty);
      }
      final unknown = AyahAudio.url(reciter: 'غير موجود', surah: 1, ayah: 1);
      expect(unknown.contains('Abdul_Basit_Murattal_64kbps'), isTrue);
    });
  });

  group('علامات الحفظ', () {
    test('تُضاف وتُزال وتُحفظ لكل سورة على حدة', () async {
      final settings = Settings.instance;
      expect(settings.hifzMemorized(1), isEmpty);

      await settings.toggleHifzMemorized(1, 5);
      await settings.toggleHifzMemorized(1, 2);
      expect(settings.hifzMemorized(1), {2, 5});
      expect(settings.hifzCount(1), 2);
      expect(settings.hifzMemorized(2), isEmpty);

      await settings.toggleHifzMemorized(1, 5);
      expect(settings.hifzMemorized(1), {2});
    });

    test('إعدادات التكرار والوقفة والسرعة محدودة بحدود معقولة', () async {
      final settings = Settings.instance;
      await settings.setHifzRepeat(50);
      expect(settings.hifzRepeat, 20);
      await settings.setHifzRepeat(0);
      expect(settings.hifzRepeat, 1);
      await settings.setHifzPauseSeconds(99);
      expect(settings.hifzPauseSeconds, 20);
      await settings.setHifzSpeed(0.75);
      expect(settings.hifzSpeed, closeTo(0.75, 0.001));
      await settings.setHifzSpeed(1.25);
      expect(settings.hifzSpeed, closeTo(1.25, 0.001));
    });
  });
}
