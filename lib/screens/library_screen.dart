import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/library_catalog.dart';
import '../data/library_repository.dart';
import '../services/library_download_service.dart';
import 'book_reader_screen.dart';

/// المكتبة: قسم مستقل جوّاه أبواب. كل كتاب بحجمه وطبعته، والتحميل بضغطة.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  bool _loading = true;
  String? _error;
  int _downloadedCount = 0;
  int _downloadedBytes = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await LibraryCatalog.instance.load();
      try {
        await LibraryRepository.instance.load();
      } catch (_) {
        // الكتب المدمجة رفاهية هنا؛ الفهرس هو الأساس.
      }
      final files = await LibraryDownloadService.instance.downloaded();
      if (!mounted) return;
      setState(() {
        _downloadedCount = files.length;
        _downloadedBytes = files.values.fold(0, (a, b) => a + b);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _openBundled() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const _BundledBooksScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalog = LibraryCatalog.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المكتبة', style: TextStyle(fontFamily: AppText.ui)),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('تعذّر تحميل المكتبة: $_error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: AppText.ui)),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      children: [
                        Text(
                          '${catalog.categories.length} أقسام • ${catalog.bookCount} كتابًا '
                          '• ${formatBytes(catalog.totalBytes)} كلها تحميل',
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.7),
                        ),
                        if (_downloadedCount > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            'على جهازك: $_downloadedCount كتابًا • ${formatBytes(_downloadedBytes)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.7, color: theme.colorScheme.primary),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.menu_book),
                            title: const Text('كتب مدمجة في التطبيق',
                                style: TextStyle(
                                    fontFamily: AppText.ui,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text(
                                '${LibraryRepository.instance.books.length} كتب تفتح فورًا بلا تحميل',
                                style: theme.textTheme.bodySmall),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: _openBundled,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final category in catalog.categories)
                          Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(category.label,
                                  style: const TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                '${category.books.length} كتابًا • ${formatBytes(category.totalBytes)}',
                                style: theme.textTheme.bodySmall,
                              ),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => LibraryCategoryScreen(
                                        category: category),
                                  ),
                                );
                                await _load();
                              },
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(LibraryCatalog.sourceNote,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(height: 1.6)),
                      ],
                    ),
                  ),
      ),
    );
  }
}

/// قائمة كتب قسم واحد: المؤلف والوفاة والطبعة والحجم، ثم التحميل أو القراءة.
class LibraryCategoryScreen extends StatefulWidget {
  const LibraryCategoryScreen({super.key, required this.category});

  final LibraryCategory category;

  @override
  State<LibraryCategoryScreen> createState() => _LibraryCategoryScreenState();
}

class _LibraryCategoryScreenState extends State<LibraryCategoryScreen> {
  final Set<String> _downloaded = {};
  final Map<String, double> _progress = {};
  final Map<String, String> _errors = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDownloaded());
  }

  Future<void> _loadDownloaded() async {
    final files = await LibraryDownloadService.instance.downloaded();
    if (!mounted) return;
    setState(() {
      _downloaded
        ..clear()
        ..addAll(files.keys);
      _loading = false;
    });
  }

  Future<void> _download(CatalogBook book) async {
    if (_progress.containsKey(book.id)) return;
    setState(() {
      _progress[book.id] = 0;
      _errors.remove(book.id);
    });
    try {
      await LibraryDownloadService.instance.download(book,
          onProgress: (value) {
        if (!mounted) return;
        setState(() => _progress[book.id] = value);
      });
      if (!mounted) return;
      setState(() {
        _progress.remove(book.id);
        _downloaded.add(book.id);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _progress.remove(book.id);
        _errors[book.id] = '$error';
      });
    }
  }

  Future<void> _open(CatalogBook book) async {
    final sections = await LibraryDownloadService.instance.sections(book.id);
    if (!mounted) return;
    if (sections == null || sections.isEmpty) {
      setState(() => _errors[book.id] = 'الملف مش موجود على الجهاز، نزّله تاني');
      _downloaded.remove(book.id);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookReaderScreen(
          book: ReaderBook(
            title: book.title,
            attribution: book.attribution,
            sections: sections,
            sourceNote: LibraryCatalog.sourceNote,
          ),
        ),
      ),
    );
  }

  Future<void> _delete(CatalogBook book) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('مسح الكتاب',
            style: TextStyle(fontFamily: AppText.ui, fontSize: 16)),
        content: Text('هتمسح «${book.title}» من الجهاز. تقدر تنزّله تاني في أي وقت.',
            style: const TextStyle(
                fontFamily: AppText.ui, fontSize: 13, height: 1.7)),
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
    await LibraryDownloadService.instance.delete(book.id);
    if (!mounted) return;
    setState(() => _downloaded.remove(book.id));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.label,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                children: [
                  for (final book in widget.category.books)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(book.title,
                                style: const TextStyle(
                                    fontFamily: AppText.ui,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    height: 1.5)),
                            const SizedBox(height: 4),
                            Text(book.attribution,
                                style: theme.textTheme.bodySmall),
                            if (book.editionLine.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(book.editionLine,
                                  style: theme.textTheme.bodySmall),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text('${book.sizeLabel} • ${book.sectionCount} بابًا',
                                    style: theme.textTheme.bodySmall),
                                const Spacer(),
                                if (_progress.containsKey(book.id))
                                  SizedBox(
                                    width: 110,
                                    child: LinearProgressIndicator(
                                      value: _progress[book.id],
                                      minHeight: 6,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  )
                                else if (_downloaded.contains(book.id)) ...[
                                  IconButton(
                                    tooltip: 'مسح',
                                    onPressed: () => _delete(book),
                                    icon: const Icon(Icons.delete_outline,
                                        size: 20),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _open(book),
                                    icon: const Icon(Icons.menu_book, size: 18),
                                    label: const Text('اقرأ',
                                        style:
                                            TextStyle(fontFamily: AppText.ui)),
                                  ),
                                ] else
                                  FilledButton.tonalIcon(
                                    onPressed: () => _download(book),
                                    icon: const Icon(Icons.download, size: 18),
                                    label: const Text('تحميل',
                                        style:
                                            TextStyle(fontFamily: AppText.ui)),
                                  ),
                              ],
                            ),
                            if (_errors.containsKey(book.id)) ...[
                              const SizedBox(height: 6),
                              Text(_errors[book.id]!,
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: theme.colorScheme.error)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(LibraryCatalog.sourceNote,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.6)),
                ],
              ),
      ),
    );
  }
}

/// الكتب المدمجة: نفس القارئ القديم، بلا تحميل.
class _BundledBooksScreen extends StatelessWidget {
  const _BundledBooksScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('كتب مدمجة',
            style: TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            for (final book in LibraryRepository.instance.books)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(book.title,
                      style: const TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(book.attribution, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 2),
                      Text('${book.shelf} • ${book.sections.length} بابًا',
                          style: theme.textTheme.bodySmall),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => BookScreen(book: book)),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(LibraryRepository.sourceNote,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.6)),
          ],
        ),
      ),
    );
  }
}

/// قارئ الكتاب المدمج.
class BookScreen extends StatefulWidget {
  const BookScreen({super.key, required this.book});

  final LibraryBook book;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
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
    final sections = LibraryRepository.instance.search(widget.book, _query);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'ابحث في الكتاب',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border:
                      OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                      child: Text(widget.book.attribution,
                          style: theme.textTheme.bodySmall)),
                  Text('${sections.length}', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const Divider(height: 16),
            Expanded(
              child: sections.isEmpty
                  ? Center(
                      child: Text('مفيش نتيجة',
                          style: TextStyle(
                              fontFamily: AppText.ui, color: theme.hintColor)),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: sections.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final section = sections[index];
                        return ListTile(
                          title: Text(
                            LibraryRepository.displayTitle(section),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 14,
                                fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(Icons.chevron_left, size: 18),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BookSectionScreen(
                                  book: widget.book, section: section),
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

class BookSectionScreen extends StatelessWidget {
  const BookSectionScreen(
      {super.key, required this.book, required this.section});

  final LibraryBook book;
  final BookSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = LibraryRepository.displayTitle(section);
    return Scaffold(
      appBar: AppBar(
        title: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          SelectableText(
            section.text,
            style: const TextStyle(
                fontFamily: AppText.quran, fontSize: 18, height: 1.9),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          Text('المصدر: ${book.title} — ${book.attribution}',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(LibraryRepository.sourceNote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
