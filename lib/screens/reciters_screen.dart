import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/reciters_repository.dart';
import '../services/settings.dart';

/// اختيار القارئ والرواية. الاختيار يُحفظ ويُطبَّق على كل السور.
class RecitersScreen extends StatefulWidget {
  const RecitersScreen({super.key});

  @override
  State<RecitersScreen> createState() => _RecitersScreenState();
}

class _RecitersScreenState extends State<RecitersScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Reciter> _all = const [];
  List<Reciter> _visible = const [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final reciters = await RecitersRepository.instance.load();
      if (!mounted) return;
      setState(() {
        _all = reciters;
        _visible = reciters;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  void _search(String value) {
    final q = value.trim();
    setState(() {
      _visible = q.isEmpty
          ? _all
          : _all.where((r) => r.name.contains(q)).toList(growable: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedId = Settings.instance.reciterId;
    return Scaffold(
      appBar: AppBar(title: const Text('اختيار القارئ')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _controller,
              onChanged: _search,
              decoration: InputDecoration(
                hintText: 'ابحث باسم القارئ',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: isDark ? AppPalette.green : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (_loading) const Expanded(child: Center(child: CircularProgressIndicator())),
          if (_error != null)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off, size: 38),
                      const SizedBox(height: 12),
                      Text(
                        'قائمة القراء تحتاج إنترنت أول مرة.\n$_error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontFamily: AppText.ui, fontSize: 12, height: 1.7),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة المحاولة',
                            style: TextStyle(fontFamily: AppText.ui)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (!_loading && _error == null)
            Expanded(
              child: ListView.builder(
                itemCount: _visible.length,
                itemBuilder: (context, index) {
                  final reciter = _visible[index];
                  final selected = reciter.id == selectedId;
                  return ListTile(
                    onTap: () => Navigator.of(context).pop(reciter),
                    leading: CircleAvatar(
                      backgroundColor:
                          (selected ? AppPalette.gold : AppPalette.green)
                              .withValues(alpha: 0.16),
                      child: Text(
                        reciter.name.characters.first,
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          color: selected ? AppPalette.gold : AppPalette.green,
                        ),
                      ),
                    ),
                    title: Text(
                      reciter.name,
                      style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 14,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: isDark ? AppPalette.paper : AppPalette.green,
                      ),
                    ),
                    subtitle: Text(
                      reciter.moshafs.map((m) => m.name).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 11,
                        color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
                      ),
                    ),
                    trailing: selected
                        ? const Icon(Icons.check_circle, color: AppPalette.gold)
                        : null,
                  );
                },
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: (isDark ? AppPalette.green : AppPalette.gold).withValues(alpha: 0.08),
            child: Text(
              'المصدر: ${RecitersRepository.source} — ${_all.length} قارئًا برواياتهم',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 10,
                color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
