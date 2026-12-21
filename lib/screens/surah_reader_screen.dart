import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/quran_audio.dart';
import '../data/quran_repository.dart';
import '../data/tafsir_service.dart';
import '../services/player_service.dart';
import '../services/settings.dart';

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
  Set<String> _bookmarks = const {};
  Timer? _saveDebounce;

  Surah get _surah => QuranRepository.instance.surah(widget.surahNumber);

  @override
  void initState() {
    super.initState();
    _bookmarks = Settings.instance.bookmarks.toSet();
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
    await PlayerService.instance.playStream(
      url: QuranAudio.surahUrl(widget.surahNumber),
      itemId: 'surah-${widget.surahNumber}',
      title: 'سورة ${_surah.name}',
      subtitle: '${QuranAudio.reciterName} — ${QuranAudio.reciterStyle}',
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
    return Scaffold(
      backgroundColor: _night ? const Color(0xFF0F1513) : null,
      appBar: AppBar(
        title: Text(_surah.name),
        actions: [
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
        ],
      ),
      body: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: _surah.ayahCount + 1,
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
                const SizedBox(height: 12),
                Divider(color: theme.dividerColor.withValues(alpha: 0.3)),
              ],
            );
          }
          final ayahNumber = index;
          final text = _surah.ayahs[ayahNumber - 1];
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
                  Text(text, textAlign: TextAlign.justify, style: textStyle),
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
                  const Text('التفسير يحتاج اتصالًا بالإنترنت', textAlign: TextAlign.center),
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
