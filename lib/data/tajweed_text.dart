import 'dart:math' as math;

import 'package:flutter/material.dart';

/// قاعدة تجويد واحدة: رمزها في النص، اسمها بالعربي، ولونها.
class TajweedRule {
  const TajweedRule(this.code, this.arabic, this.color);

  final String code;
  final String arabic;
  final Color color;
}

/// جزء من نص الآية بلون قاعدة واحدة. [rule] فاضية معناها نص عادي.
class TajweedSpan {
  const TajweedSpan(this.text, this.rule);

  final String text;
  final String rule;
}

/// نص القرآن بالتجويد الملوَّن.
///
/// المصدر: api.quran.com v4 — نص uthmani_tajweed (نفس رسم المصحف العثماني
/// المستخدم في التطبيق، حفص، 6236 آية). الألوان هي المتعارف عليها في مصاحف
/// التجويد الملوَّنة: همزة وصل، لام شمسية، مدود (طبيعي/جائز/لازم/واجب)،
/// قلقلة، إخفاء وإخفاء شفوي، إدغام بأنواعه، إقلاب، غنة.
class TajweedText {
  TajweedText._();

  static const Map<String, TajweedRule> rules = {
    'ham_wasl': TajweedRule('ham_wasl', 'همزة وصل', Color(0xFFAAAAAA)),
    'slnt': TajweedRule('slnt', 'حرف لا يُنطق', Color(0xFFAAAAAA)),
    'laam_shamsiyah': TajweedRule('laam_shamsiyah', 'لام شمسية', Color(0xFFAAAAAA)),
    'madda_normal': TajweedRule('madda_normal', 'مد طبيعي', Color(0xFF537FFF)),
    'madda_permissible': TajweedRule('madda_permissible', 'مد جائز', Color(0xFF4050FF)),
    'madda_necessary': TajweedRule('madda_necessary', 'مد لازم', Color(0xFF000EBC)),
    'qalaqah': TajweedRule('qalaqah', 'قلقلة', Color(0xFFDD0008)),
    'madda_obligatory': TajweedRule('madda_obligatory', 'مد واجب', Color(0xFF2144C1)),
    'ikhafa_shafawi': TajweedRule('ikhafa_shafawi', 'إخفاء شفوي', Color(0xFFD500B7)),
    'ikhafa': TajweedRule('ikhafa', 'إخفاء', Color(0xFF9400A8)),
    'idgham_shafawi': TajweedRule('idgham_shafawi', 'إدغام شفوي', Color(0xFF58B800)),
    'iqlab': TajweedRule('iqlab', 'إقلاب', Color(0xFF26BFFD)),
    'idgham_ghunnah': TajweedRule('idgham_ghunnah', 'إدغام بغنة', Color(0xFF169200)),
    'idgham_wo_ghunnah': TajweedRule('idgham_wo_ghunnah', 'إدغام بغير غنة', Color(0xFF169200)),
    'idgham_mutajanisayn': TajweedRule('idgham_mutajanisayn', 'إدغام متجانسين', Color(0xFFA1A1A1)),
    'idgham_mutaqaribayn': TajweedRule('idgham_mutaqaribayn', 'إدغام متقاربين', Color(0xFFA1A1A1)),
    'ghunnah': TajweedRule('ghunnah', 'غنة', Color(0xFFE58C00)),
  };

  static final RegExp _open = RegExp(r'^\[([a-z_]+)(?::\d+)?\[');

  /// بتحوّل نص الآية المعلَّم إلى أجزاء ملونة.
  static List<TajweedSpan> parse(String markup) {
    final spans = <TajweedSpan>[];
    final buffer = StringBuffer();
    final stack = <String>[];

    void flush() {
      if (buffer.isEmpty) return;
      spans.add(TajweedSpan(buffer.toString(), stack.isEmpty ? '' : stack.last));
      buffer.clear();
    }

    var i = 0;
    while (i < markup.length) {
      final ch = markup[i];
      if (ch == '[') {
        final head = markup.substring(i, math.min(i + 40, markup.length));
        final match = _open.firstMatch(head);
        if (match != null) {
          flush();
          stack.add(match.group(1)!);
          i += match.end;
          continue;
        }
      } else if (ch == ']') {
        flush();
        if (stack.isNotEmpty) stack.removeLast();
        i += 1;
        continue;
      }
      buffer.write(ch);
      i += 1;
    }
    flush();
    return spans;
  }

  /// النص من غير أي علامات — للمقارنة والبحث.
  static String plain(String markup) =>
      parse(markup).map((s) => s.text).join();

  /// يبني النص الملون جاهزًا للعرض.
  static List<TextSpan> spans(String markup,
      {required double fontSize, Color? baseColor, double height = 1.9}) {
    return [
      for (final span in parse(markup))
        TextSpan(
          text: span.text,
          style: TextStyle(
            fontSize: fontSize,
            height: height,
            color: span.rule.isEmpty
                ? baseColor
                : (rules[span.rule]?.color ?? baseColor),
          ),
        ),
    ];
  }
}
