import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/data/riwayat_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('الروايات الثلاث محمّلة بعدد آياتها الصحيح', () async {
    await RiwayatRepository.instance.load();
    final warsh = RiwayatRepository.instance.byId('warsh');
    final qalun = RiwayatRepository.instance.byId('qalun');
    final duri = RiwayatRepository.instance.byId('duri');
    expect(warsh, isNotNull);
    expect(qalun, isNotNull);
    expect(duri, isNotNull);
    // المدني الأخير (ورش وقالون) 6214 آية، والمدني الأول (الدوري) 6217
    expect(warsh!.ayahCount, 6214);
    expect(qalun!.ayahCount, 6214);
    expect(duri!.ayahCount, 6217);
    for (final r in [warsh, qalun, duri]) {
      expect(r.surahs.length, 114);
      expect(r.ayahsOf(1).length, 7);
      expect(r.ayahsOf(114).isNotEmpty, isTrue);
      expect(r.ayahsOf(1).first.trim().isEmpty, isFalse);
    }
    expect(warsh.ayahsOf(1).first, contains('بِسْمِ'));
    expect(warsh.fontFamily, 'UthmanicWarsh');
  });
}
