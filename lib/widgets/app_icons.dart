import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// مجموعة أيقونات خطية مرسومة يدويًا (SVG) بدل الإيموجي، بنفس سماكة الخط.
class AppIcons {
  static const _stroke = 'stroke="CURRENT" stroke-width="1.7" fill="none" '
      'stroke-linecap="round" stroke-linejoin="round"';

  static const home = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <path $_stroke d="M4 11.2 12 4l8 7.2V19a1 1 0 0 1-1 1h-4v-5h-6v5H5a1 1 0 0 1-1-1z"/>
</svg>''';

  static const quran = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <path $_stroke d="M12 5.5C10.4 4.4 8.3 4 5 4v14c3.3 0 5.4.4 7 1.5 1.6-1.1 3.7-1.5 7-1.5V4c-3.3 0-5.4.4-7 1.5z"/>
  <path $_stroke d="M12 5.5V19"/>
</svg>''';

  static const radio = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <circle $_stroke cx="12" cy="12" r="2.4"/>
  <path $_stroke d="M7.8 7.8a6 6 0 0 0 0 8.4M16.2 16.2a6 6 0 0 0 0-8.4"/>
  <path $_stroke d="M5 5a10 10 0 0 0 0 14M19 19a10 10 0 0 0 0-14"/>
</svg>''';

  static const adhkar = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <circle $_stroke cx="12" cy="5" r="1.8"/>
  <circle $_stroke cx="12" cy="12" r="1.8"/>
  <circle $_stroke cx="12" cy="19" r="1.8"/>
  <path $_stroke d="M12 6.8v3.4M12 13.8v3.4"/>
</svg>''';

  static const qibla = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <circle $_stroke cx="12" cy="12" r="8.5"/>
  <path $_stroke d="M12 6.5 15 15l-3-1.6L9 15z"/>
</svg>''';

  static const more = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <rect $_stroke x="4" y="4" width="6" height="6" rx="1.6"/>
  <rect $_stroke x="14" y="4" width="6" height="6" rx="1.6"/>
  <rect $_stroke x="4" y="14" width="6" height="6" rx="1.6"/>
  <rect $_stroke x="14" y="14" width="6" height="6" rx="1.6"/>
</svg>''';

  static const hadith = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <path $_stroke d="M6 4h9a3 3 0 0 1 3 3v13H9a3 3 0 0 1-3-3z"/>
  <path $_stroke d="M9 8h6M9 12h6M9 16h4"/>
</svg>''';

  static const calendar = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <rect $_stroke x="4" y="5.5" width="16" height="14" rx="2.4"/>
  <path $_stroke d="M4 10h16M8.5 3.8v3M15.5 3.8v3"/>
</svg>''';

  static const mosque = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <path $_stroke d="M5 20v-6.5C5 10.9 8.1 9 12 9s7 1.9 7 4.5V20"/>
  <path $_stroke d="M12 4c1.6 1.4 2.4 2.5 2.4 3.6 0 1.3-1.1 2.2-2.4 2.2s-2.4-.9-2.4-2.2C9.6 6.5 10.4 5.4 12 4z"/>
  <path $_stroke d="M3.5 20h17"/>
</svg>''';

  static const tv = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <rect $_stroke x="3.5" y="5" width="17" height="11" rx="2"/>
  <path $_stroke d="M9 20h6M12 16v4"/>
</svg>''';

  static const moonStar = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <path $_stroke d="M15.5 4.5a7.5 7.5 0 1 0 4 11.6 6 6 0 0 1-4-11.6z"/>
  <path $_stroke d="M18.5 4.2l.7 1.6 1.6.7-1.6.7-.7 1.6-.7-1.6-1.6-.7 1.6-.7z"/>
</svg>''';

  static const settings = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <circle $_stroke cx="12" cy="12" r="3"/>
  <path $_stroke d="M12 3.5v2.2M12 18.3v2.2M4.6 7.8l1.9 1.1M17.5 15.1l1.9 1.1M4.6 16.2l1.9-1.1M17.5 8.9l1.9-1.1"/>
</svg>''';
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.svg, {super.key, this.size = 24, this.color});

  final String svg;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? IconTheme.of(context).color ?? Colors.white;
    return SvgPicture.string(
      svg.replaceAll('CURRENT', _hex(resolved)),
      width: size,
      height: size,
    );
  }

  static String _hex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0')}';
  }
}
