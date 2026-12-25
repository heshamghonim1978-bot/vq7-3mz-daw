import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/dreams_repository.dart';

/// تفسير الأحلام من كتب معروفة باسمها ومؤلفها. مفيش أي محتوى مولَّد.
class DreamsScreen extends StatefulWidget {
  const DreamsScreen({super.key});

  @override
  State<DreamsScreen> createState() => _DreamsScreenState();
}

class _DreamsScreenState extends State<DreamsScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  int _book = 0;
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
      await DreamsRepository.instance.load();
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
    final books = DreamsRepository.instance.books;
    return Scaffold(
      appBar: AppBar(
        title: const Text('تفسير الأحلام', style: TextStyle(fontFamily: AppText.ui)),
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
                : _body(context, books),
      ),
    );
  }

  Widget _body(BuildContext context, List<DreamBook> books) {
    final book = books[_book];
    final sections = DreamsRepository.instance.search(book, _query);
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SegmentedButton<int>(
            segments: [
              for (var i = 0; i < books.length; i++)
                ButtonSegment<int>(value: i, label: Text(books[i].title)),
            ],
            selected: {_book},
            onSelectionChanged: (value) => setState(() {
              _book = value.first;
              _query = '';
              _search.clear();
            }),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'ابحث عن كلمة أو موضوع (مثال: ماء، ثعبان، طيران)',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  book.attribution,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Text('${sections.length} موضوع', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        const Divider(height: 16),
        Expanded(
          child: sections.isEmpty
              ? Center(
                  child: Text('مفيش نتيجة للكلمة دي',
                      style: TextStyle(fontFamily: AppText.ui, color: theme.hintColor)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: sections.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final section = sections[index];
                    return ListTile(
                      title: Text(
                        section.title,
                        style: const TextStyle(
                            fontFamily: AppText.ui, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        section.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.chevron_left, size: 18),
                      onTap: () => _open(book, section),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _open(DreamBook book, DreamSection section) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DreamSectionScreen(book: book, section: section),
    ));
  }
}

class DreamSectionScreen extends StatelessWidget {
  const DreamSectionScreen({super.key, required this.book, required this.section});

  final DreamBook book;
  final DreamSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(section.title,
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
              fontFamily: AppText.quran,
              fontSize: 18,
              height: 1.9,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          Text('المصدر: ${book.title} — ${book.attribution}',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(DreamsRepository.sourceNote, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text('النص منقول كما هو من المصدر، والتطبيق لا يضيف تفسيرًا من عنده.',
              style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
