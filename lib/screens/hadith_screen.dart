import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/hadith_repository.dart';
import '../data/library_repository.dart';
import '../widgets/app_icons.dart';
import 'hadith_book_screen.dart';
import 'library_screen.dart';

class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  final Map<String, bool> _ready = {};
  final Map<String, double> _progress = {};
  final Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    for (final book in kHadithBooks) {
      final ok = await HadithRepository.instance.isDownloaded(book);
      if (!mounted) return;
      setState(() => _ready[book.id] = ok);
    }
  }

  Future<void> _download(HadithBook book) async {
    setState(() {
      _progress[book.id] = 0.01;
      _errors.remove(book.id);
    });
    try {
      await HadithRepository.instance.load(
        book,
        onProgress: (value) {
          if (mounted) setState(() => _progress[book.id] = value);
        },
      );
      if (!mounted) return;
      setState(() {
        _progress.remove(book.id);
        _ready[book.id] = true;
      });
      await _open(book);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _progress.remove(book.id);
        _errors[book.id] = '$error';
      });
    }
  }

  Future<void> _open(HadithBook book) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final hadiths = await HadithRepository.instance.load(book);
      if (!mounted) return;
      Navigator.of(context).pop();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HadithBookScreen(book: book, hadiths: hadiths),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      setState(() => _errors[book.id] = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('الحديث الشريف')),
      body: IslamicPattern(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            Text(
              'النصوص من sunnah.com بأرقامها الأصلية. الكتب الكبيرة تُحمَّل مرة واحدة وتُخزَّن على الجهاز.',
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 11,
                color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
              ),
            ),
            const SizedBox(height: 14),
            for (final book in kHadithBooks) ...[
              _bookTile(book, isDark),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            Text(
              'كتب كاملة داخل التطبيق',
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? AppPalette.gold : AppPalette.green,
              ),
            ),
            const SizedBox(height: 8),
            _bundledBookTile(isDark),
          ],
        ),
      ),
    );
  }

  /// رياض الصالحين: كتاب كامل مدمج، بيفتح على الأبواب.
  Widget _bundledBookTile(bool isDark) {
    final textColor = isDark ? AppPalette.paper : AppPalette.green;
    final subColor = isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft;
    return Material(
      color: isDark ? AppPalette.green : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _openRiyad,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? AppPalette.gold.withValues(alpha: 0.14)
                  : AppPalette.green.withValues(alpha: 0.07),
            ),
          ),
          child: Row(
            children: [
              AppIcon(AppIcons.hadith,
                  size: 22, color: isDark ? AppPalette.gold : AppPalette.green),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('رياض الصالحين',
                        style: TextStyle(
                            fontFamily: AppText.ui,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textColor)),
                    const SizedBox(height: 2),
                    Text(
                      'النووي (ت 676هـ / 1277م) — مؤسسة الرسالة، الطبعة الثالثة 1419هـ',
                      style: TextStyle(
                          fontFamily: AppText.ui, fontSize: 11, color: subColor),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left,
                  size: 20, color: isDark ? AppPalette.gold : AppPalette.green),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openRiyad() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final book = await LibraryRepository.instance
          .loadBookFromAsset('assets/books/riyad.json');
      if (!mounted) return;
      Navigator.of(context).pop();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => BookScreen(book: book)),
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر فتح الكتاب: $error')),
      );
    }
  }

  Widget _bookTile(HadithBook book, bool isDark) {
    final ready = _ready[book.id] ?? false;
    final progress = _progress[book.id];
    final error = _errors[book.id];
    return Material(
      color: isDark ? AppPalette.green : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: progress != null
            ? null
            : () => ready ? _open(book) : _download(book),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? AppPalette.gold.withValues(alpha: 0.14)
                  : AppPalette.green.withValues(alpha: 0.07),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  AppIcon(AppIcons.hadith,
                      size: 22, color: isDark ? AppPalette.gold : AppPalette.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          style: TextStyle(
                            fontFamily: AppText.ui,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppPalette.paper : AppPalette.green,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${book.count} حديثًا • ${book.source}',
                          style: TextStyle(
                            fontFamily: AppText.ui,
                            fontSize: 11,
                            color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (progress == null)
                    Text(
                      ready ? 'مفتوح' : 'تحميل ${book.approxMb} م.ب',
                      style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppPalette.gold : AppPalette.green,
                      ),
                    ),
                ],
              ),
              if (progress != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress <= 0.01 ? null : progress,
                    minHeight: 6,
                    color: AppPalette.gold,
                    backgroundColor:
                        (isDark ? AppPalette.paper : AppPalette.green).withValues(alpha: 0.12),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'جارٍ التحميل… ${(progress * 100).toStringAsFixed(0)}% — لو النت قطع، اضغط تاني وهيكمّل من حيث وقف',
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 10,
                    color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
                  ),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(
                  error,
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
