import 'package:flutter/material.dart';

import '../data/adhkar_repository.dart';
import '../services/settings.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  @override
  Widget build(BuildContext context) {
    final categories = AdhkarRepository.instance.categories;
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الأذكار والتسبيح'),
          bottom: const TabBar(
            tabs: [Tab(text: 'الأذكار'), Tab(text: 'المسبحة')],
          ),
        ),
        body: TabBarView(
          children: [
            ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final category = categories[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
                      child: Icon(Icons.auto_stories, color: theme.colorScheme.primary),
                    ),
                    title: Text(
                      category.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${category.items.length} ذكرًا'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DhikrCategoryScreen(category: category),
                      ),
                    ),
                  ),
                );
              },
            ),
            const TasbihView(),
          ],
        ),
      ),
    );
  }
}

class DhikrCategoryScreen extends StatefulWidget {
  const DhikrCategoryScreen({super.key, required this.category});

  final DhikrCategory category;

  @override
  State<DhikrCategoryScreen> createState() => _DhikrCategoryScreenState();
}

class _DhikrCategoryScreenState extends State<DhikrCategoryScreen> {
  late final List<int> _remaining =
      widget.category.items.map((e) => e.repeat).toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = widget.category.items;
    final done = List.generate(items.length, (i) => _remaining[i] == 0).where((e) => e).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.title),
        actions: [
          IconButton(
            tooltip: 'إعادة العد',
            onPressed: () => setState(() {
              for (var i = 0; i < _remaining.length; i++) {
                _remaining[i] = items[i].repeat;
              }
            }),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: items.isEmpty ? 0 : done / items.length),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final dhikr = items[index];
                final remaining = _remaining[index];
                final finished = remaining == 0;
                return Card(
                  color: finished ? theme.colorScheme.primary.withValues(alpha: 0.08) : null,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (remaining > 0) setState(() => _remaining[index] = remaining - 1);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            dhikr.text,
                            style: const TextStyle(fontSize: 18, height: 2.0),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  finished ? 'تم' : 'باقي $remaining من ${dhikr.repeat}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (dhikr.reference.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    dhikr.reference,
                                    style: theme.textTheme.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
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
