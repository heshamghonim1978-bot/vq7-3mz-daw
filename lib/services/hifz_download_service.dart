import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/ayah_audio.dart';

/// تحميل تلاوة سورة كاملة آية-بآية على الجهاز عشان الحفظ يشتغل بدون إنترنت.
///
/// التخزين: <app support>/hifz/<reciter-folder>/<surah>/001.mp3
/// الملف الموجود ما بيتحمّلش تاني، والحجم المتوقع بيتقاس بعيّنة من الآيات.
class HifzDownloadService {
  HifzDownloadService._();
  static final HifzDownloadService instance = HifzDownloadService._();

  final Map<String, int> _sampleBytes = {};

  String _folderFor(String reciter) =>
      AyahAudio.reciters[reciter] ?? AyahAudio.reciters[AyahAudio.defaultReciter]!;

  Future<Directory> _surahDir(String reciter, int surah, {bool create = true}) async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(
        '${base.path}/hifz/${_folderFor(reciter)}/${surah.toString().padLeft(3, '0')}');
    if (create && !await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> fileFor(String reciter, int surah, int ayah) async {
    final dir = await _surahDir(reciter, surah);
    return File('${dir.path}/${ayah.toString().padLeft(3, '0')}.mp3');
  }

  /// هل السورة كاملة محمّلة عند القارئ ده؟
  Future<bool> isDownloaded(String reciter, int surah, int ayahCount) async {
    final dir = await _surahDir(reciter, surah, create: false);
    if (!await dir.exists()) return false;
    for (var ayah = 1; ayah <= ayahCount; ayah++) {
      final file = File('${dir.path}/${ayah.toString().padLeft(3, '0')}.mp3');
      if (!await file.exists()) return false;
      if (await file.length() < 1024) return false;
    }
    return true;
  }

  /// الحجم الفعلي المحمّل على الجهاز لسورة معينة.
  Future<int> downloadedBytes(String reciter, int surah) async {
    final dir = await _surahDir(reciter, surah, create: false);
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list()) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  /// تقدير الحجم قبل التحميل: بياخد عيّنة من ٣ آيات ويضربها في عدد الآيات.
  /// القيمة تقريبية وبتتقال للمستخدم كتقدير.
  Future<int> estimateBytes(String reciter, int surah, int ayahCount) async {
    final key = '${_folderFor(reciter)}:$surah';
    final cached = _sampleBytes[key];
    if (cached != null) return cached;
    final samples = <int>{1, (ayahCount / 2).ceil(), ayahCount};
    var total = 0;
    var counted = 0;
    for (final ayah in samples) {
      if (ayah < 1 || ayah > ayahCount) continue;
      try {
        final response = await http.head(
          Uri.parse(AyahAudio.url(reciter: reciter, surah: surah, ayah: ayah)),
        ).timeout(const Duration(seconds: 15));
        final length = int.tryParse(response.headers['content-length'] ?? '');
        if (length != null && length > 0) {
          total += length;
          counted++;
        }
      } catch (_) {
        // العيّنة مش أساسية — لو فشلت نكمّل بالمتوسط الافتراضي
      }
    }
    final average = counted == 0 ? 28000 : (total / counted).round();
    final estimate = average * ayahCount;
    _sampleBytes[key] = estimate;
    return estimate;
  }

  /// يحمّل السورة كاملة. [onProgress] بيوصله (المكتمل، الإجمالي).
  /// بيرجع عدد الملفات اللي اتحمّلت فعليًا في الجلسة دي.
  Future<int> download({
    required String reciter,
    required int surah,
    required int ayahCount,
    required void Function(int done, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    final dir = await _surahDir(reciter, surah);
    var downloaded = 0;
    for (var ayah = 1; ayah <= ayahCount; ayah++) {
      if (isCancelled != null && isCancelled()) break;
      final file = File('${dir.path}/${ayah.toString().padLeft(3, '0')}.mp3');
      if (await file.exists() && await file.length() > 1024) {
        onProgress(ayah, ayahCount);
        continue;
      }
      try {
        final response = await http.get(
          Uri.parse(AyahAudio.url(reciter: reciter, surah: surah, ayah: ayah)),
        ).timeout(const Duration(seconds: 30));
        if (response.statusCode == 200 && response.bodyBytes.length > 1024) {
          await file.writeAsBytes(response.bodyBytes, flush: true);
          downloaded++;
        }
      } catch (_) {
        // آية فشلت — نكمّل الباقي، والتحقق النهائي هيكشف الناقص
      }
      onProgress(ayah, ayahCount);
    }
    return downloaded;
  }

  /// يحذف تلاوة سورة من الجهاز.
  Future<void> delete(String reciter, int surah) async {
    final dir = await _surahDir(reciter, surah, create: false);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  /// كل ما هو محمّل: قارئ → (سورة → بايتات)
  Future<Map<String, Map<int, int>>> allDownloads() async {
    final base = await getApplicationSupportDirectory();
    final root = Directory('${base.path}/hifz');
    final out = <String, Map<int, int>>{};
    if (!await root.exists()) return out;
    await for (final reciterDir in root.list()) {
      if (reciterDir is! Directory) continue;
      final reciterName = reciterDir.path.split('/').last;
      final surahs = <int, int>{};
      await for (final surahDir in reciterDir.list()) {
        if (surahDir is! Directory) continue;
        final number = int.tryParse(surahDir.path.split('/').last);
        if (number == null) continue;
        var bytes = 0;
        await for (final entity in surahDir.list()) {
          if (entity is File) bytes += await entity.length();
        }
        if (bytes > 0) surahs[number] = bytes;
      }
      if (surahs.isNotEmpty) out[reciterName] = surahs;
    }
    return out;
  }

  static String formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} م.ب';
    }
    if (bytes >= 1024) return '${(bytes / 1024).round()} ك.ب';
    return '$bytes بايت';
  }
}
