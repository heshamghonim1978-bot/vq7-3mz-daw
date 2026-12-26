import 'dart:math' as math;

import 'package:flutter/material.dart';

/// لوحة الألوان الأساسية للتطبيق: أخضر غامق هادئ، ذهبي للتفاصيل، وأبيض مائل.
class AppPalette {
  static const green = Color(0xFF0F3D2E);
  static const greenDeep = Color(0xFF0B2B21);
  static const greenSoft = Color(0xFF17513D);
  static const gold = Color(0xFFD4AF37);
  static const goldSoft = Color(0xFFE8CE7A);
  static const paper = Color(0xFFF7F4EC);
  static const ink = Color(0xFF14231D);
  static const inkSoft = Color(0xFF4A5A52);
}

class AppText {
  static const ui = 'Tajawal';
  static const quran = 'AmiriQuran';
}

/// مقياس حجم الخط العام الذي يتحكم فيه المستخدم من الإعدادات.
final ValueNotifier<double> textScale = ValueNotifier<double>(1.0);

class AppTheme {
  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  static ThemeData _base(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? AppPalette.gold : AppPalette.green,
      onPrimary: isDark ? AppPalette.greenDeep : Colors.white,
      secondary: AppPalette.gold,
      onSecondary: AppPalette.greenDeep,
      surface: isDark ? AppPalette.green : Colors.white,
      onSurface: isDark ? AppPalette.paper : AppPalette.ink,
      surfaceContainerHighest:
          isDark ? AppPalette.greenSoft : const Color(0xFFEDE7D8),
      onSurfaceVariant: isDark ? const Color(0xFFC9C2AE) : AppPalette.inkSoft,
      outline: isDark ? const Color(0xFF2C5A48) : const Color(0xFFD8D0BD),
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      errorContainer: isDark ? const Color(0xFF5A1B16) : const Color(0xFFF9DEDC),
      onErrorContainer: isDark ? const Color(0xFFFFDAD6) : const Color(0xFF410E0B),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppPalette.greenDeep : AppPalette.paper,
      fontFamily: AppText.ui,
      // تمييز واضح للعنصر المحدد بالريموت على التلفاز.
      focusColor: AppPalette.gold.withValues(alpha: isDark ? 0.34 : 0.22),
      highlightColor: AppPalette.gold.withValues(alpha: 0.18),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: AppText.ui),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: AppText.ui,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: isDark ? AppPalette.paper : AppPalette.green,
        ),
        iconTheme: IconThemeData(color: isDark ? AppPalette.gold : AppPalette.green),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? AppPalette.green : Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark
                ? AppPalette.gold.withValues(alpha: 0.18)
                : AppPalette.green.withValues(alpha: 0.08),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        elevation: 0,
        backgroundColor: isDark ? AppPalette.green : Colors.white,
        indicatorColor: AppPalette.gold.withValues(alpha: 0.18),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: AppText.ui,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? (isDark ? AppPalette.gold : AppPalette.green)
                : (isDark ? const Color(0xFF9FB3AA) : AppPalette.inkSoft),
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? (isDark ? AppPalette.gold : AppPalette.green)
                : (isDark ? const Color(0xFF9FB3AA) : AppPalette.inkSoft),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? const Color(0xFF23493A) : const Color(0xFFE4DCC9),
        thickness: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        labelStyle: const TextStyle(fontFamily: AppText.ui, fontSize: 12),
      ),
    );
  }
}

/// نمط نص المصحف: خط نسخي مدمج (Amiri Quran) بحجم مريح وتباعد أسطر واسع.
class QuranTextStyle {
  static TextStyle of(BuildContext context, {double size = 26, bool night = false}) {
    return TextStyle(
      fontFamily: AppText.quran,
      fontSize: size,
      height: 2.0,
      color: night ? AppPalette.paper : AppPalette.ink,
    );
  }
}

/// زخرفة هندسية إسلامية شفافة تُرسم بالكود (بدون صور) بنسبة 4-6%.
class IslamicPattern extends StatelessWidget {
  const IslamicPattern({super.key, this.opacity = 0.05, this.color, this.child});

  final double opacity;
  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paintColor = color ?? (isDark ? AppPalette.gold : AppPalette.green);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _PatternPainter(color: paintColor.withValues(alpha: opacity)),
            ),
          ),
        ),
        if (child != null) child!,
      ],
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const step = 64.0;
    for (double y = -step; y < size.height + step; y += step) {
      for (double x = -step; x < size.width + step; x += step) {
        final offset = ((y / step).round().isEven) ? step / 2 : 0.0;
        _star8(canvas, paint, Offset(x + offset, y), step * 0.42);
      }
    }
  }

  /// نجمة ثمانية: مربعان متقاطعان بزاوية 45 درجة.
  void _star8(Canvas canvas, Paint paint, Offset center, double radius) {
    for (var i = 0; i < 2; i++) {
      final angle = i * math.pi / 4;
      final path = Path();
      for (var corner = 0; corner < 4; corner++) {
        final a = angle + corner * math.pi / 2;
        final point = Offset(
          center.dx + radius * math.cos(a),
          center.dy + radius * math.sin(a),
        );
        if (corner == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) =>
      oldDelegate.color != color;
}


/// هل نعرض بواجهة التلفاز؟ شاشات التلفاز بلا لمس وأكبر من الجوال.
bool isTvLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.shortestSide >= 500 && size.width >= 900;
}

/// غلاف يجعل أي عنصر قابلًا للتركيز بالريموت ويرسم إطارًا ذهبيًا واضحًا حوله.
/// يُستعمل للأزرار التي كانت تعتمد على اللمس وحده.
class TvTap extends StatefulWidget {
  const TvTap({
    super.key,
    required this.onTap,
    required this.child,
    this.circle = false,
    this.radius = 16,
    this.autofocus = false,
    this.label,
  });

  final VoidCallback onTap;
  final Widget child;
  final bool circle;
  final double radius;
  final bool autofocus;
  final String? label;

  @override
  State<TvTap> createState() => _TvTapState();
}

class _TvTapState extends State<TvTap> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      autofocus: widget.autofocus,
      onShowFocusHighlight: (value) {
        if (value != _focused) setState(() => _focused = value);
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: widget.label,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius:
                  widget.circle ? null : BorderRadius.circular(widget.radius),
              border: Border.all(
                color: _focused ? AppPalette.gold : Colors.transparent,
                width: 3,
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
