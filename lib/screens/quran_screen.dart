import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/quran_audio.dart';
import '../data/quran_repository.dart';
import '../services/settings.dart';
import 'surah_reader_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  final TextEditingController _controller = TextEditingController();
  List<AyahHit> _results = const [];
  bool _searching = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _runSearch(String value) {
    setState(() {
      _searching = value.trim().length >= 2;
      _results = _searching ? QuranRepository.instance.search(value) : const [];
    });
  }

  void _openReader(int surah, int ayah) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(surahNumber: surah, initialAyah: ayah),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    final settings = Settings.instance;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('المصحف الشريف')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              controller: _controller,
              onChanged: _runSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'ابحث في آيات القرآن',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          _runSearch('');
                        },
                      ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (_searching)
            Expanded(
              child: _results.isEmpty
                  ? const Center(child: Text('لا توجد نتائج'))
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final hit = _results[index];
                        return ListTile(
                          leading: CircleAvatar(
                            radius: 18,
                            child: Text('${hit.surah}:${hit.ayah}', style: const TextStyle(fontSize: 11)),
                          ),
                          title: Text(
                            hit.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppText.quran,
                              fontSize: 16,
                              height: 1.9,
                            ),
                          ),
                          subtitle: Text(repo.surah(hit.surah).name),
                          onTap: () => _openReader(hit.surah, hit.ayah),
                        );
                      },
                    ),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: repo.surahs.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Card(
                      margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      color: theme.colorScheme.primary,
                      child: ListTile(
                        onTap: () => _openReader(settings.lastSurah, settings.lastAyah),
                        leading: const Icon(Icons.bookmark_added, color: Colors.white),
                        title: const Text(
                          'متابعة القراءة',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${repo.surah(settings.lastSurah).name} — الآية ${settings.lastAyah}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16),
                      ),
                    );
                  }
                  final surah = repo.surahs[index - 1];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                      child: Text(
                        '${surah.number}',
                        style: TextStyle(color: theme.colorScheme.primary, fontSize: 13),
                      ),
                    ),
                    title: Text(surah.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${surah.ayahCount} آية'),
                    onTap: () => _openReader(surah.number, 1),
                  );
                },
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            child: Text(
              'نص المصحف: Tanzil.net (رخصة CC BY 3.0) — التلاوة: ${QuranAudio.reciterName} من ${QuranAudio.sourceName}',
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: theme.hintColor),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
