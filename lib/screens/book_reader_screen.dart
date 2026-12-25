import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/library_repository.dart' show BookSection;

/// كتاب جاهز للقراءة: مدمج أو محمّل من المكتبة.
class ReaderBook {
  const ReaderBook({
    required this.title,
    required this.attribution,
    required this.sections,
    required this.sourceNote,
  });

  final String title;
  final String attribution;
  final List<BookSection> sections;
  final String sourceNote;
}

/// عنوان الباب: عنوان المصدر، ولو مفيش عنوان نبدأ من أول النص.
String readerSectionTitle(BookSection section) {
  final title = section.title.trim();
  if (title.isNotEmpty) return title;
  final text = section.text.trim().replaceAll('\n', ' ');
  return text.length <= 60 ? text : '${text.substring(0, 60)}…';
}

/// البحث في أبواب الكتاب بالعنوان أو بالنص.
List<BookSection> searchSections(List<BookSection> sections, String query) {
  final q = query.trim();
  if (q.isEmpty) return sections;
  return sections
      .where((section) =>
          section.title.contains(q) || section.text.contains(q))
      .toList(growable: false);
}

/// قارئ الكتاب: بحث، قائمة أبواب، ونص الباب كما هو مع مصدره.
class BookReaderScreen extends StatefulWidget {
  const BookReaderScreen({super.key, required this.book});

  final ReaderBook book;

  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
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
    final sections = searchSections(widget.book.sections, _query);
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
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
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
                            readerSectionTitle(section),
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
                              builder: (_) => ReaderSectionScreen(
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

class ReaderSectionScreen extends StatelessWidget {
  const ReaderSectionScreen(
      {super.key, required this.book, required this.section});

  final ReaderBook book;
  final BookSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(readerSectionTitle(section),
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
          Text(book.sourceNote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
