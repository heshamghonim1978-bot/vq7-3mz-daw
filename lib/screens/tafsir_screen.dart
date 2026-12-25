import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/adhkar_repository.dart';
import '../data/quran_repository.dart';
import '../data/tafsir_repository.dart';
import '../services/tafsir_download_service.dart';

/// قسم التفسير: التفاسير بأسماء أصحابها. الجلالين مدمج، والأربعة الكبار
/// بيتحمّلوا مرة واحدة بحجمهم الظاهر قبل التحميل، وكل واحد بيتشال لوحده.
class TafsirScreen extends StatefulWidget {
  const TafsirScreen({super.key});

  @override
  State<TafsirScreen> createState() => _TafsirScreenState();
}

class _TafsirScreenState extends State<TafsirScreen> {
  final Map<String, bool> _ready = {};
  final Map<String, double> _progress = {};
  final Map<String, String> _errors = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    await TafsirRepository.instance.load();
    for (final item in TafsirDownloadService.available) {
      final count = await TafsirDownloadService.instance.downloadedCount(item.id);
      if (!mounted) return;
      setState(() => _ready[item.id] = count >= 114);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _download(DownloadableTafsir item) async {
    setState(() {
      _progress[item.id] = 0.01;
      _errors.remove(item.id);
    });
    try {
      await TafsirDownloadService.instance.download(item.id, onProgress: (done, total) {
        if (mounted) setState(() => _progress[item.id] = done / total);
      });
      if (!mounted) return;
      setState(() {
        _progress.remove(item.id);
        _ready[item.id] = true;
      });
      await _open(item.id);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _progress.remove(item.id);
        _errors[item.id] = '$error';
      });
    }
  }

  Future<void> _delete(DownloadableTafsir item) async {
    await TafsirDownloadService.instance.delete(item.id);
    if (!mounted) return;
    setState(() => _ready[item.id] = false);
  }

  Future<void> _open(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TafsirSurahListScreen(tafsirId: id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('التفسير', style: TextStyle(fontFamily: AppText.ui)),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                children: [
                  Text(
                    'كل تفسير باسم صاحبه، ونصه من مصدره كما هو. التفاسير الكبيرة تُحمَّل مرة واحدة وتُخزَّن على الجهاز.',
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: 12),
                  _card(
                    title: TafsirRepository.title,
                    author: TafsirRepository.author,
                    trailing: 'مدمج',
                    subtitle: 'المصدر: ${TafsirRepository.sourceName}',
                    onTap: () => _open(TafsirRepository.id),
                    theme: theme,
                  ),
                  for (final item in TafsirDownloadService.available)
                    _card(
                      title: item.title,
                      author: item.author,
                      trailing: _ready[item.id] == true
                          ? 'محفوظ'
                          : (_progress.containsKey(item.id)
                              ? '${(_progress[item.id]! * 100).round()}%'
                              : '${item.approxMb} م.ب'),
                      subtitle: 'المصدر: ${TafsirDownloadService.sourceName}',
                      progress: _progress[item.id],
                      error: _errors[item.id],
                      onTap: () {
                        if (_ready[item.id] == true) {
                          unawaited(_open(item.id));
                        } else if (!_progress.containsKey(item.id)) {
                          unawaited(_download(item));
                        }
                      },
                      onDelete: _ready[item.id] == true
                          ? () => unawaited(_delete(item))
                          : null,
                      theme: theme,
                    ),
                ],
              ),
      ),
    );
  }

  Widget _card({
    required String title,
    required String author,
    required String trailing,
    required String subtitle,
    required ThemeData theme,
    VoidCallback? onTap,
    VoidCallback? onDelete,
    double? progress,
    String? error,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: progress != null ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: TextStyle(
                            fontFamily: AppText.ui,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppPalette.paper : AppPalette.green)),
                  ),
                  Text(trailing,
                      style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppPalette.gold : AppPalette.green)),
                ],
              ),
              const SizedBox(height: 4),
              Text(author, style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
              if (progress != null) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress == 0 ? null : progress),
              ],
              if (error != null) ...[
                const SizedBox(height: 6),
                Text('تعذّر التحميل: $error',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.error)),
              ],
              if (onDelete != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('حذف من الجهاز',
                        style: TextStyle(fontFamily: AppText.ui, fontSize: 12)),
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

/// قائمة سور التفسير المختار.
class TafsirSurahListScreen extends StatefulWidget {
  const TafsirSurahListScreen({super.key, required this.tafsirId});

  final String tafsirId;

  @override
  State<TafsirSurahListScreen> createState() => _TafsirSurahListScreenState();
}

class _TafsirSurahListScreenState extends State<TafsirSurahListScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = QuranRepository.instance;
    final needle = AdhkarRepository.normalizeArabic(_query).trim();
    final surahs = <int>[
      for (var s = 1; s <= 114; s++)
        if (needle.isEmpty ||
            AdhkarRepository.normalizeArabic(repo.surah(s).name).contains(needle))
          s,
    ];
    final title = widget.tafsirId == TafsirRepository.id
        ? TafsirRepository.title
        : (TafsirDownloadService.instance.byId(widget.tafsirId)?.title ?? '');
    return Scaffold(
      appBar: AppBar(
        title: Text(title,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم السورة',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border:
                      OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                itemCount: surahs.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final number = surahs[index];
                  final surah = repo.surah(number);
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 14,
                      child: Text('$number', style: const TextStyle(fontSize: 11)),
                    ),
                    title: Text(surah.name,
                        style:
                            const TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                    subtitle: Text('${surah.ayahCount} آية',
                        style: theme.textTheme.bodySmall),
                    trailing: const Icon(Icons.chevron_left, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TafsirSurahScreen(
                            tafsirId: widget.tafsirId, surah: number),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TafsirSurahScreen extends StatefulWidget {
  const TafsirSurahScreen({super.key, required this.tafsirId, required this.surah});

  final String tafsirId;
  final int surah;

  @override
  State<TafsirSurahScreen> createState() => _TafsirSurahScreenState();
}

class _TafsirSurahScreenState extends State<TafsirSurahScreen> {
  final Map<int, String> _tafsir = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final data = QuranRepository.instance.surah(widget.surah);
    for (var ayah = 1; ayah <= data.ayahCount; ayah++) {
      String? text;
      if (widget.tafsirId == TafsirRepository.id) {
        text = TafsirRepository.instance.forAyah(widget.surah, ayah);
      } else {
        text = await TafsirDownloadService.instance
            .forAyah(widget.tafsirId, widget.surah, ayah);
      }
      if (text != null) _tafsir[ayah] = text;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = QuranRepository.instance.surah(widget.surah);
    return Scaffold(
      appBar: AppBar(
        title: Text(data.name,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
              itemCount: data.ayahCount,
              separatorBuilder: (_, __) => const Divider(height: 20),
              itemBuilder: (context, index) {
                final ayah = index + 1;
                final text = _tafsir[ayah];
                return InkWell(
                  onTap: text == null
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TafsirAyahScreen(
                                  surah: widget.surah, ayah: ayah, text: text),
                            ),
                          ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.4)),
                            ),
                            child: Text('$ayah',
                                style: const TextStyle(
                                    fontFamily: AppText.ui, fontSize: 11)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              data.ayahs[index],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontFamily: AppText.quran,
                                  fontSize: 17,
                                  height: 1.7),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        text ?? 'لا تعليق على هذه الآية في المصدر.',
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppText.quran,
                          fontSize: 15,
                          height: 1.8,
                          color: text == null ? theme.hintColor : null,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class TafsirAyahScreen extends StatelessWidget {
  const TafsirAyahScreen(
      {super.key, required this.surah, required this.ayah, required this.text});

  final int surah;
  final int ayah;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = QuranRepository.instance.surah(surah);
    return Scaffold(
      appBar: AppBar(
        title: Text('${data.name} — الآية $ayah',
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              data.ayahs[ayah - 1],
              textAlign: TextAlign.justify,
              style: const TextStyle(
                  fontFamily: AppText.quran, fontSize: 20, height: 2.0),
            ),
          ),
          const SizedBox(height: 16),
          SelectableText(
            text,
            style: const TextStyle(
                fontFamily: AppText.quran, fontSize: 18, height: 1.95),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          Text('المصدر: ${TafsirDownloadService.sourceName}',
              style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
