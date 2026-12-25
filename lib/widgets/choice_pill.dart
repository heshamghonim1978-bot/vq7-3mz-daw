import 'package:flutter/material.dart';

import '../core/design.dart';

/// زر اختيار بسيط بلون نص صريح.
///
/// مش بنعتمد على ChoiceChip الافتراضي: على أجهزة كتير طلع النص غير مقروء
/// (أبيض على أبيض) فالمستخدم مش شايف غير الاختيار المحدد. هنا اللون مكتوب
/// صريح في الحالتين، فكل القيم بتظهر دايمًا.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.minWidth = 52,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedText = isDark ? AppPalette.greenDeep : Colors.white;
    final normalText = isDark ? AppPalette.paper : AppPalette.ink;
    final selectedFill = isDark ? AppPalette.gold : AppPalette.green;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minWidth: minWidth, minHeight: 42),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? selectedFill : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected
                  ? selectedFill
                  : (isDark ? AppPalette.goldSoft : AppPalette.green)
                      .withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppText.ui,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? selectedText : normalText,
            ),
          ),
        ),
      ),
    );
  }
}
