import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// رواية من الروايات الثلاث المدمجة (حفص هي الأصل في التطبيق).
class Riwaya {
  const Riwaya({
    required this.id,
    required this.name,
    required this.qiraah,
    required this.fontFamily,
    required this.surahs,
  });

  final String id;
  final String name;
  final String qiraah;
  final String fontFamily;
  final List<List<String>> surahs;

  int get ayahCount => surahs.fold(0, (sum, list) => sum + list.length);

  List<String> ayahsOf(int surah) {
    if (surah < 1 || surah > surahs.length) return const [];
    return surahs[surah - 1];
  }
}

/// نصوص الروايات: ورش، قالون، الدوري — من مجموعة quran-ws/quran-text.
///
/// النصوص المنشورة عن مجمع الملك فهد لطباعة المصحف الشريف، والمجموعة تذكر
/// أن العمل نفسه برخصة CC BY 4.0 مع إعفاء من الإسناد داخل المنتج، وأن نص
/// المصحف نفسه تحت شروط مجمع الملك فهد. التطبيق مجاني بلا إعلانات ولا
/// مشتريات ولا حسابات، والمصدر مذكور في شاشة المصادر؛ ولو اعترض صاحب حق
/// يُحذف النص في تحديث.
class RiwayatRepository {
  RiwayatRepository._();

  static final RiwayatRepository instance = RiwayatRepository._();

  static const String sourceName = 'quran-ws/quran-text — نصوص مجمع الملك فهد';

  /// ترتيب العرض: الاسم العربي ومعرّف الملف وخط الخط.
  static const List<({String id, String label, String fontFamily})> available = [
    (id: 'warsh', label: 'ورش عن نافع', fontFamily: 'UthmanicWarsh'),
    (id: 'qalun', label: 'قالون عن نافع', fontFamily: 'UthmanicQalun'),
    (id: 'duri', label: 'الدوري عن أبي عمرو', fontFamily: 'UthmanicDuri'),
  ];

  final Map<String, Riwaya> _riwayat = {};
  bool _loaded = false;

  bool get loaded => _loaded;

  Riwaya? byId(String id) => _riwayat[id];

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/quran/riwayat.json');
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final map = (decoded['riwayat'] as Map?) ?? const {};
    for (final entry in available) {
      final data = map[entry.id];
      if (data is! Map) continue;
      final surahs = (data['surahs'] as List? ?? const [])
          .whereType<List>()
          .map((s) => s.map((e) => e.toString()).toList(growable: false))
          .toList(growable: false);
      _riwayat[entry.id] = Riwaya(
        id: entry.id,
        name: (data['name'] ?? entry.label).toString(),
        qiraah: (data['qiraah'] ?? '').toString(),
        fontFamily: entry.fontFamily,
        surahs: surahs,
      );
    }
    _loaded = true;
  }
}
