import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../data/hadith_repository.dart';
import 'hifz_download_service.dart';
import 'library_download_service.dart';
import '../data/reciters_repository.dart';
import '../data/tafsir_service.dart';

class StorageUsage {
  const StorageUsage({
    required this.hadithPerBook,
    required this.tafsirBytes,
    required this.surahBytes,
    this.libraryBytes = 0,
    this.libraryCount = 0,
    this.hifzEntries = const [],
  });

  final Map<String, int> hadithPerBook;
  final int tafsirBytes;
  final int surahBytes;

  /// كتب المكتبة المحمّلة: الحجم الكلي وعدد الكتب.
  final int libraryBytes;
  final int libraryCount;

  /// تلاوات الحفظ المحمّلة: (القارئ، رقم السورة، البايتات)
  final List<({String reciter, int surah, int bytes})> hifzEntries;

  int get hadithBytes => hadithPerBook.values.fold(0, (a, b) => a + b);
  int get hifzBytes => hifzEntries.fold(0, (a, b) => a + b.bytes);
  int get total =>
      hadithBytes + tafsirBytes + surahBytes + hifzBytes + libraryBytes;
}

/// حساب ومسح المساحة التي تستهلكها التحميلات على الجهاز.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  Future<Directory> _dir(String name) async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/$name');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<int> _dirSize(Directory dir) async {
    var total = 0;
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) total += await entity.length();
      }
    } catch (_) {
      // تجاهل أخطاء القراءة الفردية.
    }
    return total;
  }

  Future<StorageUsage> compute() async {
    final hadithDir = await _dir('hadith');
    final perBook = <String, int>{};
    for (final book in kHadithBooks.where((b) => !b.bundled)) {
      final file = File('${hadithDir.path}/${book.id}.json');
      perBook[book.id] = await file.exists() ? await file.length() : 0;
    }
    final tafsirBytes = await _dirSize(await _dir('tafsir'));
    final surahBytes = await _dirSize(await _dir('surahs'));
    final libraryFiles = await LibraryDownloadService.instance.downloaded();
    final libraryBytes = libraryFiles.values.fold(0, (a, b) => a + b);
    final hifz = <({String reciter, int surah, int bytes})>[];
    final downloads = await HifzDownloadService.instance.allDownloads();
    downloads.forEach((folder, surahs) {
      surahs.forEach((surah, bytes) {
        hifz.add((reciter: folder, surah: surah, bytes: bytes));
      });
    });
    hifz.sort((a, b) => b.bytes.compareTo(a.bytes));
    return StorageUsage(
      hadithPerBook: perBook,
      tafsirBytes: tafsirBytes,
      surahBytes: surahBytes,
      libraryBytes: libraryBytes,
      libraryCount: libraryFiles.length,
      hifzEntries: hifz,
    );
  }

  Future<void> clearHadith(HadithBook book) async {
    await HadithRepository.instance.delete(book);
  }

  Future<void> clearTafsir() async {
    final dir = await _dir('tafsir');
    await dir.delete(recursive: true);
  }

  Future<void> clearLibrary() async {
    final dir = await _dir('library');
    await dir.delete(recursive: true);
  }

  Future<void> clearSurahs() async {
    final dir = await _dir('surahs');
    await dir.delete(recursive: true);
  }

  /// يمسح تلاوة سورة محمّلة للحفظ. [folder] هو مجلد القارئ على الجهاز.
  Future<void> clearHifzSurah(String folder, int surah) async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(
        '${base.path}/hifz/$folder/${surah.toString().padLeft(3, '0')}');
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<void> clearAllHifz() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/hifz');
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<void> clearAll() async {
    for (final book in kHadithBooks.where((b) => !b.bundled)) {
      await clearHadith(book);
    }
    await clearTafsir();
    await clearLibrary();
    await clearSurahs();
    await clearAllHifz();
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes بايت';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} ك.ب';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} م.ب';
  }

  static const bundledNote =
      'المصحف والأذكار والأربعون النووية والقدسية والمواقيت والتقويم مدمجة في التطبيق '
      'ولا تُحسب هنا.';
}

/// حجم ملفات القراء المحمّلة يُحسب من مجلد surahs مباشرة.
const String recitersStorageHint = RecitersRepository.source;
