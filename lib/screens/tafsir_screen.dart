import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/adhkar_repository.dart';
import '../data/quran_repository.dart';
import '../data/tafsir_repository.dart';

/// قسم التفسير: التفاسير بأسماء أصحابها، وكل نص من مصدره كما هو.
class TafsirScreen extends StatefulWidget {
  const TafsirScreen({super.key});

  @override
  State<TafsirScreen> createState() => _TafsirScreenState();
}

class _TafsirScreenState extends State<TafsirScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await TafsirRepository.instance.load();
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$error';
        });
      }
    }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('التفسير', style: TextStyle(fontFamily: AppText.ui)),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('تعذّر تحميل التفسير: $_error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: AppText.ui)),
                    ),
                  )
                : Column(
                    children: [
                      Card(
                        margin: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(TafsirRepository.title,
                                  style: TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(TafsirRepository.author,
                                  style: theme.textTheme.bodySmall),
                              const SizedBox(height: 4),
                              Text('المصدر: ${TafsirRepository.sourceName}',
                                  style: theme.textTheme.bodySmall),
                              const SizedBox(height: 4),
                              Text(
                                'النص منقول كما هو من المصدر. الآيات اللي ملهاش تعليق في المصدر بتظهر بعلامة «لا تعليق في المصدر».',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(height: 1.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                        child: TextField(
                          controller: _search,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            hintText: 'ابحث باسم السورة',
                            prefixIcon: const Icon(Icons.search),
                            isDense: true,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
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
                                child: Text('$number',
                                    style: const TextStyle(fontSize: 11)),
                              ),
                              title: Text(surah.name,
                                  style: const TextStyle(
                                      fontFamily: AppText.ui, fontSize: 14)),
                              subtitle: Text('${surah.ayahCount} آية',
                                  style: theme.textTheme.bodySmall),
                              trailing: const Icon(Icons.chevron_left, size: 18),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => TafsirSurahScreen(surah: number),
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

class TafsirSurahScreen extends StatelessWidget {
  const TafsirSurahScreen({super.key, required this.surah});

  final int surah;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = QuranRepository.instance.surah(surah);
    return Scaffold(
      appBar: AppBar(
        title: Text(data.name,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
        itemCount: data.ayahCount,
        separatorBuilder: (_, __) => const Divider(height: 20),
        itemBuilder: (context, index) {
          final ayah = index + 1;
          final tafsir = TafsirRepository.instance.forAyah(surah, ayah);
          return InkWell(
            onTap: tafsir == null
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            TafsirAyahScreen(surah: surah, ayah: ayah, text: tafsir),
                      ),
                    ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: theme.colorScheme.primary.withValues(alpha: 0.4)),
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
                            fontFamily: AppText.quran, fontSize: 17, height: 1.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tafsir ?? 'لا تعليق على هذه الآية في المصدر.',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppText.quran,
                    fontSize: 15,
                    height: 1.8,
                    color: tafsir == null ? theme.hintColor : null,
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
          Text('المصدر: ${TafsirRepository.title} — ${TafsirRepository.author}',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(TafsirRepository.sourceName, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
