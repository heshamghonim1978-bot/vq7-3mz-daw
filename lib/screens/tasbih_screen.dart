import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design.dart';
import '../data/adhkar_repository.dart';
import '../services/settings.dart';
import '../services/tasbih_bridge.dart';

/// شاشة المسبحة المستقلة. نفس جسم الشاشة (TasbihPanel) مستخدم في تبويب
/// «مسبحة» جوه الأذكار، فمفيش عدّادين ولا شكلين.
class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المسبحة', style: TextStyle(fontFamily: AppText.ui)),
      ),
      body: const SafeArea(child: TasbihPanel()),
    );
  }
}

class TasbihPanel extends StatefulWidget {
  const TasbihPanel({super.key});

  @override
  State<TasbihPanel> createState() => _TasbihPanelState();
}

class _TasbihPanelState extends State<TasbihPanel> with WidgetsBindingObserver {
  static const List<int> _goals = <int>[33, 99, 100, 1000];

  int _count = 0;
  int _goal = 33;
  int _lifetime = 0;
  String _phrase = AdhkarRepository.tasbihPhrases.first;

  /// بعد أول لمسة في الشاشة، ردّ الأداة المتأخر مايلغيش عدّاد المستخدم.
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // الشاشة بتفتح فورًا بقيم التخزين المحلي، ومش بتستنى رد الأداة.
    _count = Settings.instance.tasbihCount;
    _goal = Settings.instance.tasbihGoal;
    unawaited(_syncFromNative());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // الأداة ممكن تكون زوّدت العدّاد والتطبيق مقفول — نقرأ الحالة تاني.
    if (state == AppLifecycleState.resumed) {
      // الأداة ممكن تكون زوّدت العدّاد والتطبيق مقفول — نقرأ الحالة تاني.
      _touched = false;
      unawaited(_syncFromNative());
    }
  }

  /// بتقرأ العدّاد المشترك من الجهاز (نفس المكان اللي أداة الشاشة الرئيسية
  /// بتكتب فيه) من غير ما تعطّل الشاشة لو الأداة مش متاحة.
  Future<void> _syncFromNative() async {
    final native = await TasbihBridge.read();
    if (native == null || !mounted || _touched) return;
    setState(() {
      _count = native.count;
      _goal = native.goal > 0 ? native.goal : 33;
      _phrase = native.phrase.isEmpty
          ? AdhkarRepository.tasbihPhrases.first
          : native.phrase;
      _lifetime = native.lifetime;
    });
  }

  Future<void> _save() async {
    _touched = true;
    await Settings.instance.setTasbihGoal(_goal);
    await Settings.instance.setTasbihCount(_count);
    unawaited(TasbihBridge.write(TasbihState(
      count: _count,
      goal: _goal,
      phrase: _phrase,
      lifetime: _lifetime,
    )));
  }

  Future<void> _increment() async {
    HapticFeedback.lightImpact();
    setState(() {
      _count += 1;
      _lifetime += 1;
    });
    await _save();
  }

  Future<void> _decrement() async {
    if (_count == 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _count -= 1;
      if (_lifetime > 0) _lifetime -= 1;
    });
    await _save();
  }

  Future<void> _reset() async {
    if (_count == 0) return;
    setState(() => _count = 0);
    await _save();
  }

  Future<void> _setGoal(int goal) async {
    setState(() => _goal = goal);
    await _save();
  }

  Future<void> _setPhrase(String phrase) async {
    setState(() => _phrase = phrase);
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _goal <= 0 ? 0.0 : (_count / _goal).clamp(0.0, 1.0);
    final done = _goal > 0 && _count >= _goal;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Center(
          child: Semantics(
            button: true,
            label: 'عدّاد التسبيح، اضغط للتسبيح',
            child: GestureDetector(
              key: const ValueKey('tasbih_tap'),
              onTap: _increment,
              child: SizedBox(
                width: 230,
                height: 230,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 230,
                      height: 230,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        backgroundColor:
                            theme.colorScheme.primary.withValues(alpha: 0.12),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _phrase,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppText.quran,
                            fontSize: 19,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$_count',
                          style: const TextStyle(
                            fontFamily: AppText.ui,
                            fontSize: 46,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'الهدف $_goal',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            done ? 'أتممت الهدف — تقبّل الله' : 'اضغط الدائرة للتسبيح',
            style: theme.textTheme.bodySmall?.copyWith(
              color: done ? theme.colorScheme.primary : null,
              fontWeight: done ? FontWeight.bold : null,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final phrase in AdhkarRepository.tasbihPhrases)
              ChoiceChip(
                label: Text(
                  phrase,
                  style: const TextStyle(fontFamily: AppText.quran, fontSize: 14),
                ),
                selected: _phrase == phrase,
                onSelected: (_) => unawaited(_setPhrase(phrase)),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('الهدف: ', style: TextStyle(fontFamily: AppText.ui)),
            for (final goal in _goals)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text('$goal'),
                  selected: _goal == goal,
                  onSelected: (_) => unawaited(_setGoal(goal)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _count == 0 ? null : () => unawaited(_decrement()),
              icon: const Icon(Icons.remove),
              label: const Text('تراجع'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _count == 0 ? null : () => unawaited(_reset()),
              icon: const Icon(Icons.restart_alt),
              label: const Text('تصفير'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إجمالي اليوم: $_count',
                    style: const TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                const SizedBox(height: 6),
                Text('الإجمالي الكلي: $_lifetime',
                    style: const TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                const SizedBox(height: 10),
                Text(
                  'أداة المسبحة على الشاشة الرئيسية: اضغط مطوّل على الشاشة '
                  'الرئيسية ← «الأدوات» ← نور القرآن ← المسبحة. الأداة بتزوّد '
                  'نفس العدّاد اللي هنا، ولو ضغطت على الأداة نفسها بتفتح الشاشة دي.',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
