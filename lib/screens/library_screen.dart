import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/library_repository.dart';

/// المكتبة: كتب مدمجة باسم مؤلفها وسنة وفاته والطبعة، والنص كما هو.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await LibraryRepository.instance.load();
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
                      child: Text('تعذّر تحميل الكتب: $_error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: AppText.ui)),
                    ),
                  )
                : ListView(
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
                                Text(book.attribution,
                                    style: theme.textTheme.bodySmall),
                                const SizedBox(height: 2),
                                Text('${book.shelf} • ${book.sections.length} بابًا',
                                    style: theme.textTheme.bodySmall),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => BookScreen(book: book)),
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
