import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design.dart';
import '../data/hadith_repository.dart';
import '../services/settings.dart';
import '../widgets/app_icons.dart';

class HadithBookScreen extends StatefulWidget {
  const HadithBookScreen({super.key, required this.book, required this.hadiths});

  final HadithBook book;
  final List<Hadith> hadiths;

  @override
  State<HadithBookScreen> createState() => _HadithBookScreenState();
}

class _HadithBookScreenState extends State<HadithBookScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Hadith> _visible = const [];
  Set<String> _bookmarks = const {};

  @override
  void initState() {
    super.initState();
    _visible = widget.hadiths;
    _bookmarks = Settings.instance.hadithBookmarks.toSet();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String value) {
    setState(() {
      _visible = value.trim().length < 2
          ? widget.hadiths
          : HadithRepository.instance.search(widget.hadiths, value);
    });
  }

  Future<void> _copy(Hadith hadith) async {
    await Clipboard.setData(ClipboardData(
      text: '${hadith.text}\n\n— ${widget.book.title}، حديث ${hadith.number} (${widget.book.source})',
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ الحديث')),
    );
  }

  Future<void> _bookmark(Hadith hadith) async {
    final key = '${widget.book.id}:${hadith.number}';
    final added = await Settings.instance.toggleHadithBookmark(key);
    setState(() => _bookmarks = Settings.instance.hadithBookmarks.toSet());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(added ? 'أُضيفت العلامة' : 'أُزيلت العلامة')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.title),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              child: Text(
                '${widget.hadiths.length}',
                style: TextStyle(
                  fontFamily: AppText.ui,
                  fontSize: 12,
                  color: isDark ? AppPalette.gold : AppPalette.green,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _controller,
              onChanged: _search,
              decoration: InputDecoration(
                hintText: 'ابحث في نص الأحاديث',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: isDark
                    ? AppPalette.green
                    : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _visible.isEmpty
                ? const Center(child: Text('لا توجد نتائج'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: _visible.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final hadith = _visible[index];
                      final key = '${widget.book.id}:${hadith.number}';
                      final marked = _bookmarks.contains(key);
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? AppPalette.green : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: marked
                                ? AppPalette.gold
                                : (isDark
                                    ? AppPalette.gold.withValues(alpha: 0.12)
                                    : AppPalette.green.withValues(alpha: 0.07)),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppPalette.gold.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${hadith.number}',
                                    style: const TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppPalette.gold,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'نسخ',
                                  onPressed: () => _copy(hadith),
                                  icon: const Icon(Icons.copy_all_outlined, size: 18),
                                ),
                                IconButton(
                                  tooltip: 'علامة',
                                  onPressed: () => _bookmark(hadith),
                                  icon: Icon(
                                    marked ? Icons.bookmark : Icons.bookmark_border,
                                    size: 18,
                                    color: marked ? AppPalette.gold : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hadith.text,
                              style: TextStyle(
                                fontFamily: AppText.quran,
                                fontSize: 17,
                                height: 2.0,
                                color: isDark ? AppPalette.paper : AppPalette.ink,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
