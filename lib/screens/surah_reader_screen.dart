import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/quran_repository.dart';
import '../data/reader_text.dart';
import '../data/riwayat_repository.dart';
import '../data/tajweed_repository.dart';
import '../data/tajweed_text.dart';
import '../data/translation_repository.dart';
import '../data/tafsir_service.dart';
import '../services/settings.dart';
import 'surah_player_screen.dart';

class SurahReaderScreen extends StatefulWidget {
  const SurahReaderScreen({super.key, required this.surahNumber, this.initialAyah = 1});

  final int surahNumber;
  final int initialAyah;

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final ScrollController _scroll = ScrollController();
  late int _currentAyah = widget.initialAyah;
  bool _night = false;
  bool _showTranslation = false;
  bool _showTajweed = false;
  String _riwayaId = ReaderText.hafs;
  Set<String> _bookmarks = const {};
  Timer? _saveDebounce;

  Surah get _surah => QuranRepository.instance.surah(widget.surahNumber);

  bool get _isHafs => _riwayaId == ReaderText.hafs;

  int get _ayahCount => ReaderText.ayahCount(_riwayaId, _surah);

  String _ayahText(int ayahNumber) => ReaderText.ayah(_riwayaId, _surah, ayahNumber);

  Future<void> _pickRiwaya() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('الرواية',
                  style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ),
            for (final id in [ReaderText.hafs, 'warsh', 'qalun', 'duri'])
              ListTile(
                title: Text(ReaderText.label(id),
                    style: const TextStyle(fontFamily: AppText.ui)),
                subtitle: id == ReaderText.hafs
                    ? const Text('نص المصحف المدمج',
                        style: TextStyle(fontFamily: AppText.ui, fontSize: 11))
                    : null,
                trailing: _riwayaId == id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(id),
              ),
          ],
        ),
      ),
    );
    if (selected == null || selected == _riwayaId) return;
    if (selected != ReaderText.hafs) await RiwayatRepository.instance.load();
    await Settings.instance.setRiwaya(selected);
    if (!mounted) return;
    setState(() {
      _riwayaId = selected;
      if (selected != ReaderText.hafs) {
        _showTajweed = false;
        _showTranslation = false;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _bookmarks = Settings.instance.bookmarks.toSet();
    _riwayaId = Settings.instance.riwaya;
    if (_riwayaId != ReaderText.hafs) unawaited(RiwayatRepository.instance.load());
    _night = Theme.of(context).brightness == Brightness.dark;
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _saveDebounce?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    if (max <= 0) return;
    final ratio = (_scroll.offset / max).clamp(0.0, 1.0);
    final approx = 1 + (ratio * (_surah.ayahCount - 1)).round();
    if (approx != _currentAyah) {
      _currentAyah = approx;
      _saveDebounce?.cancel();
      _saveDebounce = Timer(const Duration(milliseconds: 800), () {
        Settings.instance.savePosition(widget.surahNumber, _currentAyah);
      });
    }
  }

  Future<void> _toggleBookmark(int ayah) async {
    final added = await Settings.instance.toggleBookmark(widget.surahNumber, ayah);
    setState(() => _bookmarks = Settings.instance.bookmarks.toSet());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(added ? 'أُضيفت العلامة المرجعية' : 'أُزيلت العلامة المرجعية')),
    );
  }

  Future<void> _playSurah() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahPlayerScreen(surahNumber: widget.surahNumber),
      ),
    );
  }

  void _showTafsirDownload() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => TafsirDownloadSheet(surah: widget.surahNumber),
    );
  }

  void _openAyahSheet(int ayah) {
    Settings.instance.savePosition(widget.surahNumber, ayah);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return DefaultTabController(
          length: kTafsirSources.length,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_surah.name} — الآية $ayah',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      IconButton(
                        tooltip: 'علامة مرجعية',
                        onPressed: () => _toggleBookmark(ayah),
                        icon: Icon(
                          _bookmarks.contains('${widget.surahNumber}:$ayah')
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                        ),
                      ),
                      IconButton(
                        tooltip: 'تشغيل التلاوة',
                        onPressed: _playSurah,
                        icon: const Icon(Icons.play_circle_outline),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  tabs: [for (final t in kTafsirSources) Tab(text: t.name)],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      for (final source in kTafsirSources)
                        _TafsirView(
                          source: source,
                          surah: widget.surahNumber,
                          ayah: ayah,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = QuranTextStyle.of(context, size: 26, night: _night);
    final translation = TranslationRepository.instance;
    return Scaffold(
      backgroundColor: _night ? const Color(0xFF0F1513) : null,
      appBar: AppBar(
        title: Text(_surah.name),
        actions: [
          IconButton(
            tooltip: 'الرواية: ${ReaderText.label(_riwayaId)}',
            onPressed: _pickRiwaya,
            icon: const Icon(Icons.menu_book_outlined),
          ),
          IconButton(
            tooltip: _night ? 'وضع نهاري' : 'وضع ليلي',
            onPressed: () => setState(() => _night = !_night),
            icon: Icon(_night ? Icons.light_mode : Icons.dark_mode),
          ),
          IconButton(
            tooltip: 'تشغيل السورة',
            onPressed: _playSurah,
            icon: const Icon(Icons.headphones),
          ),
          IconButton(
            tooltip: _showTranslation ? 'إخفاء الترجمة' : 'ترجمة المعاني (إنجليزية)',
            onPressed: () async {
              if (!_showTranslation) {
                await TranslationRepository.instance.load();
              }
              if (mounted) setState(() => _showTranslation = !_showTranslation);
            },
            icon: Icon(_showTranslation ? Icons.translate : Icons.translate_outlined,
                color: _showTranslation ? theme.colorScheme.secondary : null),
          ),
          IconButton(
            tooltip: _showTajweed ? 'إخفاء التجويد' : 'التجويد الملوَّن',
            onPressed: () async {
              if (!_showTajweed) {
                await TajweedRepository.instance.load();
              }
              if (mounted) setState(() => _showTajweed = !_showTajweed);
            },
            icon: Icon(_showTajweed ? Icons.palette : Icons.palette_outlined,
                color: _showTajweed ? theme.colorScheme.secondary : null),
          ),
          IconButton(
            tooltip: 'تحميل تفسير السورة',
            onPressed: () => _showTafsirDownload(),
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: _ayahCount + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              children: [
                const SizedBox(height: 8),
                Text(
                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                  textAlign: TextAlign.center,
                  style: textStyle.copyWith(
                    color: _night ? const Color(0xFFC9A227) : theme.colorScheme.primary,
                  ),
                ),
                if (_showTranslation) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'ترجمة المعاني بالإنجليزية — ${TranslationRepository.translator} (${TranslationRepository.year}). الترجمة ليست القرآن.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: AppText.ui, fontSize: 10.5),
                    ),
                  ),
                ],
                if (!_isHafs) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'رواية ${ReaderText.label(_riwayaId)} — النص من مجموعة quran-ws (نصوص مجمع الملك فهد)، وعدد الآيات وترقيمها يختلف عن رواية حفص.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: AppText.ui, fontSize: 10.5),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Divider(color: theme.dividerColor.withValues(alpha: 0.3)),
              ],
            );
          }
          final ayahNumber = index;
          final text = _ayahText(ayahNumber);
          final isBookmarked = _bookmarks.contains('${widget.surahNumber}:$ayahNumber');
          return InkWell(
            onTap: () => _openAyahSheet(ayahNumber),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: isBookmarked
                    ? theme.colorScheme.secondary.withValues(alpha: 0.12)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isHafs &&
                      _showTajweed &&
                      TajweedRepository.instance.markup(widget.surahNumber, ayahNumber) != null)
                    RichText(
                      textAlign: TextAlign.justify,
                      textDirection: TextDirection.rtl,
                      text: TextSpan(
                        children: TajweedText.spans(
                          TajweedRepository.instance.markup(widget.surahNumber, ayahNumber)!,
                          fontSize: textStyle.fontSize ?? 20,
                          baseColor: textStyle.color,
                          height: textStyle.height ?? 1.9,
                        ),
                      ),
                    )
                  else
                    Text(text,
                        textAlign: TextAlign.justify,
                        style: _isHafs
                            ? textStyle
                            : textStyle.copyWith(
                                fontFamily: ReaderText.fontFamily(_riwayaId))),
                  if (_showTranslation) ...[
                    const SizedBox(height: 6),
                    Text(
                      translation.ayah(widget.surahNumber, ayahNumber) ?? '',
                      textAlign: TextAlign.left,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 12.5,
                        height: 1.6,
                        color: _night
                            ? const Color(0xFF9FB3AA)
                            : theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        '$ayahNumber',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TafsirView extends StatefulWidget {
  const _TafsirView({required this.source, required this.surah, required this.ayah});

  final TafsirSource source;
  final int surah;
  final int ayah;

  @override
  State<_TafsirView> createState() => _TafsirViewState();
}

class _TafsirViewState extends State<_TafsirView> {
  late final Future<String> _future =
      TafsirService.instance.fetch(widget.source, widget.surah, widget.ayah);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 32),
                  const SizedBox(height: 12),
                  const Text(
                    'التفسير غير محفوظ لهذه السورة ومحتاج إنترنت',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'المصدر: ${widget.source.name} — ${widget.source.author}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text(
              snapshot.data ?? '',
              style: const TextStyle(fontSize: 17, height: 2.0),
            ),
          ],
        );
      },
    );
  }
}

/// تحميل تفسير سورة كاملة وحفظه على الجهاز، أو مسحه.
class TafsirDownloadSheet extends StatefulWidget {
  const TafsirDownloadSheet({super.key, required this.surah});

  final int surah;

  @override
  State<TafsirDownloadSheet> createState() => _TafsirDownloadSheetState();
}

class _TafsirDownloadSheetState extends State<TafsirDownloadSheet> {
  final Map<String, bool> _saved = {};
  final Map<String, double> _progress = {};
  final Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    for (final source in kTafsirSources) {
      final saved = await TafsirService.instance.isSurahSaved(source, widget.surah);
      if (!mounted) return;
      setState(() => _saved[source.id] = saved);
    }
  }

  Future<void> _download(TafsirSource source) async {
    setState(() {
      _progress[source.id] = 0.01;
      _errors.remove(source.id);
    });
    try {
      await TafsirService.instance.downloadSurah(
        source,
        widget.surah,
        onProgress: (value) {
          if (mounted) setState(() => _progress[source.id] = value);
        },
      );
      if (!mounted) return;
      setState(() {
        _progress.remove(source.id);
        _saved[source.id] = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _progress.remove(source.id);
        _errors[source.id] = '$error';
      });
    }
  }

  Future<void> _delete(TafsirSource source) async {
    await TafsirService.instance.deleteSurah(source, widget.surah);
    if (!mounted) return;
    setState(() => _saved[source.id] = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'تفسير السورة بدون إنترنت',
              style: TextStyle(
                  fontFamily: AppText.ui, fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'التحميل مرة واحدة لكل سورة، ويُحفظ على الجهاز ويعمل بعدها بدون نت.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            for (final source in kTafsirSources) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(source.name,
                                  style: const TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              Text(source.author,
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        if (_progress[source.id] != null)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else if (_saved[source.id] ?? false)
                          Row(
                            children: [
                              const Icon(Icons.check_circle,
                                  color: AppPalette.gold, size: 20),
                              IconButton(
                                tooltip: 'مسح',
                                onPressed: () => _delete(source),
                                icon: const Icon(Icons.delete_outline, size: 18),
                              ),
                            ],
                          )
                        else
                          TextButton.icon(
                            onPressed: () => _download(source),
                            icon: const Icon(Icons.download, size: 16),
                            label: const Text('تحميل',
                                style: TextStyle(fontFamily: AppText.ui)),
                          ),
                      ],
                    ),
                    if (_progress[source.id] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(
                          value: _progress[source.id]! <= 0.01
                              ? null
                              : _progress[source.id],
                          color: AppPalette.gold,
                          minHeight: 4,
                        ),
                      ),
                    if (_errors[source.id] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _errors[source.id]!,
                          style: TextStyle(
                              fontFamily: AppText.ui,
                              fontSize: 11,
                              color: theme.colorScheme.error),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
