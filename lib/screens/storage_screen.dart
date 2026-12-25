import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/hadith_repository.dart';
import '../data/quran_repository.dart';
import '../services/storage_service.dart';

class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  StorageUsage? _usage;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      await QuranRepository.instance.load();
    } catch (_) {
      // أسماء السور رفاهية — لو فشلت نعرض الرقم
    }
    final usage = await StorageService.instance.compute();
    if (!mounted) return;
    setState(() {
      _usage = usage;
      _loading = false;
    });
  }

  Future<void> _confirmClear(String label, Future<void> Function() action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('مسح التحميلات',
            style: TextStyle(fontFamily: AppText.ui, fontSize: 16)),
        content: Text('هتمسح $label من الجهاز. تقدر تنزّلها تاني في أي وقت.',
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 13, height: 1.7)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء', style: TextStyle(fontFamily: AppText.ui)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('مسح', style: TextStyle(fontFamily: AppText.ui)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await action();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final usage = _usage;
    return Scaffold(
      appBar: AppBar(title: const Text('المساحة المستخدمة')),
      body: _loading || usage == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppPalette.green, AppPalette.greenDeep],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppPalette.gold.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إجمالي التحميلات',
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 12,
                          color: AppPalette.paper.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        StorageService.formatBytes(usage.total),
                        style: const TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.paper,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'التطبيق نفسه 56 م.ب، والتحميلات دي على الجهاز وتقدر تمسحها.',
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 10,
                          color: AppPalette.paper.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _row(
                  isDark,
                  title: 'صحيح البخاري',
                  subtitle: StorageService.formatBytes(usage.hadithPerBook['bukhari'] ?? 0),
                  onDelete: (usage.hadithPerBook['bukhari'] ?? 0) == 0
                      ? null
                      : () => _confirmClear('صحيح البخاري', () async {
                            await StorageService.instance.clearHadith(
                              kHadithBooks.firstWhere((b) => b.id == 'bukhari'),
                            );
                          }),
                ),
                _row(
                  isDark,
                  title: 'صحيح مسلم',
                  subtitle: StorageService.formatBytes(usage.hadithPerBook['muslim'] ?? 0),
                  onDelete: (usage.hadithPerBook['muslim'] ?? 0) == 0
                      ? null
                      : () => _confirmClear('صحيح مسلم', () async {
                            await StorageService.instance.clearHadith(
                              kHadithBooks.firstWhere((b) => b.id == 'muslim'),
                            );
                          }),
                ),
                if (usage.libraryCount > 0)
                  _row(
                    isDark,
                    title: 'كتب المكتبة',
                    subtitle:
                        '${usage.libraryCount} كتابًا — ${StorageService.formatBytes(usage.libraryBytes)}',
                    onDelete: () => _confirmClear(
                        'كتب المكتبة', StorageService.instance.clearLibrary),
                  ),
                _row(
                  isDark,
                  title: 'التفسير المحفوظ',
                  subtitle: StorageService.formatBytes(usage.tafsirBytes),
                  onDelete: usage.tafsirBytes == 0
                      ? null
                      : () => _confirmClear('التفسير', StorageService.instance.clearTafsir),
                ),
                if (usage.hifzEntries.isNotEmpty) ...[
                  _row(
                    isDark,
                    title: 'تلاوات الحفظ أوفلاين',
                    subtitle:
                        '${usage.hifzEntries.length} سورة — ${StorageService.formatBytes(usage.hifzBytes)}',
                    onDelete: () => _confirmClear(
                        'كل تلاوات الحفظ', StorageService.instance.clearAllHifz),
                  ),
                  for (final entry in usage.hifzEntries)
                    _row(
                      isDark,
                      title: _surahLabel(entry.surah),
                      subtitle:
                          '${entry.reciter.replaceAll('_', ' ')} — ${StorageService.formatBytes(entry.bytes)}',
                      onDelete: () => _confirmClear(
                        _surahLabel(entry.surah),
                        () => StorageService.instance
                            .clearHifzSurah(entry.reciter, entry.surah),
                      ),
                    ),
                ],
                _row(
                  isDark,
                  title: 'التلاوات المحمّلة',
                  subtitle: StorageService.formatBytes(usage.surahBytes),
                  onDelete: usage.surahBytes == 0
                      ? null
                      : () => _confirmClear('التلاوات', StorageService.instance.clearSurahs),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: usage.total == 0
                      ? null
                      : () => _confirmClear('كل التحميلات', StorageService.instance.clearAll),
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text('مسح كل التحميلات',
                      style: TextStyle(fontFamily: AppText.ui)),
                ),
                const SizedBox(height: 16),
                Text(
                  StorageService.bundledNote,
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 10,
                    height: 1.7,
                    color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                  ),
                ),
              ],
            ),
    );
  }

  String _surahLabel(int number) {
    final repo = QuranRepository.instance;
    if (repo.isLoaded && number >= 1 && number <= repo.surahs.length) {
      return 'سورة ${repo.surah(number).name}';
    }
    return 'سورة رقم $number';
  }

  Widget _row(
    bool isDark, {
    required String title,
    required String subtitle,
    VoidCallback? onDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppPalette.green : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppPalette.gold.withValues(alpha: 0.12)
              : AppPalette.green.withValues(alpha: 0.07),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppPalette.paper : AppPalette.green)),
                Text(subtitle,
                    style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 11,
                        color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft)),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline,
                size: 20,
                color: onDelete == null
                    ? (isDark ? const Color(0xFF4A5A52) : const Color(0xFFCFC7B4))
                    : (isDark ? AppPalette.gold : AppPalette.green)),
          ),
        ],
      ),
    );
  }
}
