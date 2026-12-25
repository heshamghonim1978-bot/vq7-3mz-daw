import 'dart:async';

import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/adhkar_repository.dart';
import '../services/settings.dart';

/// قسم الأذكار والأدعية على شكل «حصن المسلم» كامل: تبويب أذكار/أدعية،
/// بحث يتجاهل التشكيل، شبكة أبواب، عدّاد لكل ذكر، ومفضلة.
class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  int _tab = 0; // 0 = أذكار، 1 = أدعية
  Set<String> _favorites = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _favorites = Settings.instance.adhkarFavorites;
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      await AdhkarRepository.instance.load();
    } catch (_) {
      // الشاشة تعرض رسالة لو التحميل فشل
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final repo = AdhkarRepository.instance;
    final hasQuery = _query.trim().isNotEmpty;
    final chapters = hasQuery
        ? repo.search(_query)
        : (_tab == 0 ? repo.athkarChapters : repo.duaChapters);
    final showTasbih = _tab == 2 && !hasQuery;

    return Scaffold(
      body: IslamicPattern(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    Text(
                      'الأذكار',
                      style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppPalette.paper : AppPalette.green,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${repo.totalItems} ذكر ودعاء',
                      style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 11,
                        color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: _tabButton('الأذكار', 0, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _tabButton('الأدعية', 1, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _tabButton('المسبحة', 2, isDark)),
                  ],
                ),
              ),
              if (!showTasbih) Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'بحث في الأذكار والأدعية',
                    hintStyle: const TextStyle(fontFamily: AppText.ui, fontSize: 13),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: hasQuery
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  style: const TextStyle(fontFamily: AppText.ui, fontSize: 14),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              Expanded(
                child: showTasbih
                    ? const TasbihView()
                    : _loading
                    ? const Center(child: CircularProgressIndicator())
                    : chapters.isEmpty
                        ? Center(
                            child: Text(
                              hasQuery ? 'مفيش نتائج للبحث' : 'مفيش أبواب',
                              style: const TextStyle(fontFamily: AppText.ui),
                            ),
                          )
                        : (hasQuery || _tab == 1)
                            ? _listView(chapters, isDark)
                            : _gridView(chapters, isDark),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabButton(String label, int index, bool isDark) {
    final selected = _tab == index;
    final color = isDark ? AppPalette.gold : AppPalette.green;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppText.ui,
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: selected
                  ? (isDark ? AppPalette.greenDeep : Colors.white)
                  : color,
            ),
          ),
        ),
      ),
    );
  }

  Widget _gridView(List<DhikrChapter> chapters, bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.95,
      ),
      itemCount: chapters.length + 1,
      itemBuilder: (context, index) {
        if (index == chapters.length) return _customCard(isDark);
        return _chapterCard(chapters[index], isDark);
      },
    );
  }

  Widget _chapterCard(DhikrChapter chapter, bool isDark) {
    final favorite = _favorites.contains('chapter:${chapter.id}');
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _openChapter(chapter),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppPalette.green : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppPalette.gold.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  favorite ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: favorite
                      ? AppPalette.gold
                      : (isDark ? Colors.white54 : Colors.black38),
                ),
                const Spacer(),
                Icon(
                  _iconFor(chapter.title),
                  size: 22,
                  color: isDark ? AppPalette.gold : AppPalette.green,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              chapter.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: isDark ? AppPalette.paper : AppPalette.ink,
              ),
            ),
            const Spacer(),
            Text(
              '${chapter.count} ذكر ودعاء',
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 10.5,
                color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppPalette.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${chapter.id}',
                  style: const TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _customCard(bool isDark) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: _openCustomAdhkar,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppPalette.green : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: (isDark ? AppPalette.gold : AppPalette.green).withValues(alpha: 0.7),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.add_circle_outline,
                size: 22, color: isDark ? AppPalette.gold : AppPalette.green),
            const SizedBox(height: 10),
            Text(
              'أذكاري الخاصة',
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isDark ? AppPalette.paper : AppPalette.ink,
              ),
            ),
            const Spacer(),
            Text(
              'أضف ذكرًا أو دعاءً بنفسك',
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 10.5,
                color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listView(List<DhikrChapter> chapters, bool isDark) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: chapters.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final chapter = chapters[index];
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openChapter(chapter),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppPalette.green : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppPalette.gold.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: (isDark ? AppPalette.gold : AppPalette.green)
                            .withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    '${chapter.id}',
                    style: const TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 11,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    chapter.title,
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppPalette.paper : AppPalette.ink,
                    ),
                  ),
                ),
                if (_favorites.contains('chapter:${chapter.id}'))
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Icon(Icons.favorite, size: 14, color: AppPalette.gold),
                  ),
                Text(
                  '${chapter.count}',
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 11,
                    color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openChapter(DhikrChapter chapter) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DhikrChapterScreen(chapter: chapter),
    ));
  }

  void _openCustomAdhkar() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const CustomAdhkarScreen(),
    ));
  }

  IconData _iconFor(String title) {
    if (title.contains('صباح') || title.contains('استيقاظ')) {
      return Icons.wb_sunny_outlined;
    }
    if (title.contains('مساء') || title.contains('نوم')) {
      return Icons.nightlight_outlined;
    }
    if (title.contains('مسجد')) return Icons.mosque_outlined;
    if (title.contains('طعام') || title.contains('شراب')) {
      return Icons.restaurant_outlined;
    }
    if (title.contains('سفر') || title.contains('ركوب')) {
      return Icons.directions_car_outlined;
    }
    if (title.contains('مريض') || title.contains('ميت')) {
      return Icons.healing_outlined;
    }
    if (title.contains('صلاة') || title.contains('سجود') || title.contains('ركوع')) {
      return Icons.menu_book_outlined;
    }
    if (title.contains('مطر') || title.contains('ريح') || title.contains('رعد')) {
      return Icons.cloud_outlined;
    }
    if (title.contains('استغفار') || title.contains('توبة')) {
      return Icons.volunteer_activism_outlined;
    }
    return Icons.auto_awesome_outlined;
  }
}

/// شاشة باب واحد: كل ذكر بعدّاده، وزر تمرير تلقائي، ومفضلة.
class DhikrChapterScreen extends StatefulWidget {
  const DhikrChapterScreen({super.key, required this.chapter});
  final DhikrChapter chapter;

  @override
  State<DhikrChapterScreen> createState() => _DhikrChapterScreenState();
}

class _DhikrChapterScreenState extends State<DhikrChapterScreen> {
  final ScrollController _scroll = ScrollController();
  late List<int> _remaining;
  bool _autoScroll = false;
  Timer? _timer;
  bool _favorite = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.chapter.items.map((i) => i.repeat).toList();
    _favorite =
        Settings.instance.adhkarFavorites.contains('chapter:${widget.chapter.id}');
    _autoScroll = Settings.instance.autoScrollEnabled;
    if (_autoScroll) _startAutoScroll();
  }

  void _startAutoScroll() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_scroll.hasClients) return;
      final position = _scroll.position;
      if (position.pixels >= position.maxScrollExtent - 4) {
        _timer?.cancel();
        if (mounted) setState(() => _autoScroll = false);
        return;
      }
      _scroll.animateTo(
        (position.pixels + 90).clamp(0, position.maxScrollExtent),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppPalette.gold : AppPalette.green;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.chapter.title,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 15)),
        actions: [
          IconButton(
            tooltip: 'تمرير تلقائي',
            onPressed: () async {
              setState(() => _autoScroll = !_autoScroll);
              await Settings.instance.setAutoScrollEnabled(_autoScroll);
              if (_autoScroll) {
                _startAutoScroll();
              } else {
                _timer?.cancel();
              }
            },
            icon: Icon(_autoScroll
                ? Icons.pause_circle_outline
                : Icons.play_circle_outline),
          ),
          IconButton(
            tooltip: 'مفضلة',
            onPressed: () async {
              final added = await Settings.instance
                  .toggleAdhkarFavorite('chapter:${widget.chapter.id}');
              if (mounted) setState(() => _favorite = added);
            },
            icon: Icon(_favorite ? Icons.favorite : Icons.favorite_border,
                color: _favorite ? AppPalette.gold : null),
          ),
        ],
      ),
      body: IslamicPattern(
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          itemCount: widget.chapter.items.length + 1,
          itemBuilder: (context, index) {
            if (index == widget.chapter.items.length) {
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'المصدر: ${AdhkarRepository.instance.source}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              );
            }
            final item = widget.chapter.items[index];
            final remaining = _remaining[index];
            final done = remaining <= 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppPalette.green : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: (done ? accent : AppPalette.gold).withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.text,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: AppText.quran,
                      fontSize: 19,
                      height: 1.9,
                      color: isDark ? AppPalette.paper : AppPalette.ink,
                    ),
                  ),
                  if (item.reference.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(item.reference,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppPalette.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.repeat > 1 ? 'التكرار: ${item.repeat}' : 'مرة واحدة',
                          style:
                              const TextStyle(fontFamily: AppText.ui, fontSize: 11),
                        ),
                      ),
                      const Spacer(),
                      if (item.repeat > 1)
                        FilledButton.tonal(
                          onPressed: done
                              ? () => setState(() => _remaining[index] = item.repeat)
                              : () =>
                                  setState(() => _remaining[index] = remaining - 1),
                          child: Text(
                            done ? 'أعد' : 'عدّ ($remaining)',
                            style:
                                const TextStyle(fontFamily: AppText.ui, fontSize: 12),
                          ),
                        ),
                      if (done)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(Icons.check_circle,
                              color: AppPalette.gold, size: 20),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// أذكار المستخدم الخاصة — تُضاف يدويًا وتُخزَّن على الجهاز.
class CustomAdhkarScreen extends StatefulWidget {
  const CustomAdhkarScreen({super.key});

  @override
  State<CustomAdhkarScreen> createState() => _CustomAdhkarScreenState();
}

class _CustomAdhkarScreenState extends State<CustomAdhkarScreen> {
  List<Map<String, String>> _items = const [];

  @override
  void initState() {
    super.initState();
    _items = Settings.instance.customAdhkar;
  }

  Future<void> _add() async {
    final titleController = TextEditingController();
    final textController = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ذكر جديد', style: TextStyle(fontFamily: AppText.ui)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'العنوان (اختياري)'),
              style: const TextStyle(fontFamily: AppText.ui),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: textController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'نص الذكر'),
              style: const TextStyle(fontFamily: AppText.ui),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved == true && textController.text.trim().isNotEmpty) {
      await Settings.instance.addCustomDhikr(
        title: titleController.text.trim(),
        text: textController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _items = Settings.instance.customAdhkar);
    }
    titleController.dispose();
    textController.dispose();
  }

  Future<void> _remove(int index) async {
    await Settings.instance.removeCustomDhikr(index);
    if (!mounted) return;
    setState(() => _items = Settings.instance.customAdhkar);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('أذكاري الخاصة',
            style: TextStyle(fontFamily: AppText.ui, fontSize: 15)),
        actions: [
          IconButton(onPressed: _add, icon: const Icon(Icons.add)),
        ],
      ),
      body: IslamicPattern(
        child: _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'لسه مفيش أذكار خاصة. اضغط + وأضف ذكرك بنفسك — بيتخزن على جهازك فقط.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return Card(
                    child: ListTile(
                      title: item['title']!.isEmpty
                          ? null
                          : Text(item['title']!,
                              style: const TextStyle(fontFamily: AppText.ui)),
                      subtitle: Text(item['text']!,
                          style:
                              const TextStyle(fontFamily: AppText.quran, height: 1.8)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => _remove(index),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
class TasbihView extends StatefulWidget {
  const TasbihView({super.key});

  @override
  State<TasbihView> createState() => _TasbihViewState();
}

class _TasbihViewState extends State<TasbihView> {
  int _count = 0;
  int _goal = 100;
  String _phrase = AdhkarRepository.tasbihPhrases.first;

  @override
  void initState() {
    super.initState();
    _count = Settings.instance.tasbihCount;
    _goal = Settings.instance.tasbihGoal;
  }

  Future<void> _increment() async {
    final next = _count + 1;
    setState(() => _count = next);
    await Settings.instance.setTasbihCount(next);
  }

  Future<void> _reset() async {
    setState(() => _count = 0);
    await Settings.instance.setTasbihCount(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _goal == 0 ? 0.0 : (_count / _goal).clamp(0.0, 1.0);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Center(
          child: GestureDetector(
            onTap: _increment,
            child: SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _phrase,
                        style: TextStyle(
                          fontSize: 18,
                          color: theme.colorScheme.primary,
                          fontFamilyFallback: const ['Noto Naskh Arabic'],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$_count',
                        style: const TextStyle(fontSize: 44, fontWeight: FontWeight.bold),
                      ),
                      Text('الهدف $_goal', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'اضغط الدائرة للتسبيح',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final phrase in AdhkarRepository.tasbihPhrases)
              ChoiceChip(
                label: Text(phrase),
                selected: _phrase == phrase,
                onSelected: (_) => setState(() => _phrase = phrase),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('الهدف اليومي: '),
            for (final goal in const [33, 100, 1000])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text('$goal'),
                  selected: _goal == goal,
                  onSelected: (_) async {
                    setState(() => _goal = goal);
                    await Settings.instance.setTasbihGoal(goal);
                  },
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('تصفير العدّاد'),
          ),
        ),
      ],
    );
  }
}
