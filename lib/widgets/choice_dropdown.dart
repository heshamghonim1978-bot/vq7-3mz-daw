import 'package:flutter/material.dart';

import '../core/design.dart';

/// حقل اختيار صغير: بيبان فيه الاختيار الحالي وهو مقفول، ويفتح قائمة قصيرة.
///
/// بياخد عرضه من الأب (Expanded في صف) عشان كذا اختيار يفضلوا في سطر واحد،
/// والألوان مكتوبة صريحة في الحالتين: المفتوح والمقفول.
class ChoiceDropdown<T> extends StatelessWidget {
  const ChoiceDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.valueLabel,
  });

  /// اسم الحقل، بيظهر صغير فوق القيمة.
  final String label;
  final T value;
  final List<T> items;
  final ValueChanged<T> onChanged;

  /// شكل القيمة في الحقل وفي القائمة، الافتراضي نص القيمة نفسه.
  final String Function(T value)? valueLabel;

  String _text(T item) => valueLabel?.call(item) ?? '$item';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppPalette.paper : AppPalette.ink;
    final hintColor = isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft;
    final accent = isDark ? AppPalette.gold : AppPalette.green;
    final menuColor = isDark ? const Color(0xFF12352B) : Colors.white;

    return PopupMenuButton<T>(
      tooltip: label,
      initialValue: value,
      onSelected: onChanged,
      color: menuColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem<T>(
            value: item,
            height: 42,
            child: Row(
              children: [
                Icon(
                  item == value ? Icons.check : Icons.circle_outlined,
                  size: item == value ? 16 : 8,
                  color: item == value ? accent : hintColor,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _text(item),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 14,
                      fontWeight:
                          item == value ? FontWeight.bold : FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 10,
                      height: 1.2,
                      color: hintColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _text(value),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 20, color: textColor),
          ],
        ),
      ),
    );
  }
}
