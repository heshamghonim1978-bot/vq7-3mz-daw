import 'package:flutter/material.dart';

import '../core/design.dart';
import '../core/dates.dart';
import '../data/hijri_calendar.dart';
import '../data/prayer_times.dart';
import '../widgets/app_icons.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _weekdays = arabicWeekdaysSaturdayFirst;

  /// أسماء مختصرة واضحة للشبكة (بدون «ال» عشان ماتتلخبطش).
  static const _gregorianMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  late HijriMonth _month;

  @override
  void initState() {
    super.initState();
    final today = HijriCalendar.instance.hijriOf(DateTime.now());
    _month = HijriCalendar.instance.monthOf(today.year, today.month);
  }

  void _shift(int delta) {
    var year = _month.year;
    var month = _month.month + delta;
    if (month > 12) {
      month = 1;
      year += 1;
    } else if (month < 1) {
      month = 12;
      year -= 1;
    }
    setState(() {
      _month = HijriCalendar.instance.monthOf(year, month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    final upcoming = <({IslamicEvent event, DateTime? date})>[
      for (final event in kIslamicEvents)
        (event: event, date: HijriCalendar.instance.nextOccurrence(event)),
    ]..sort((a, b) {
        final da = a.date;
        final db = b.date;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('التقويم والمناسبات')),
      body: IslamicPattern(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => _shift(-1),
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        _month.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppPalette.paper : AppPalette.green,
                        ),
                      ),
                      Text(
                        'اليوم: ${_bothDates(todayDate)}',
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 11,
                          color: isDark
                              ? const Color(0xFFB9C7C0)
                              : AppPalette.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _shift(1),
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final day in _weekdays)
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          day,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: AppText.ui,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFF8FA39A)
                                : AppPalette.inkSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _grid(context, isDark, todayDate),
            const SizedBox(height: 8),
            Text(
              'التواريخ الهجرية تقديرية بالحساب الفلكي، وقد تختلف يومًا عن الرؤية الشرعية.',
              style: TextStyle(
                fontFamily: AppText.ui,
                fontSize: 10,
                color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                AppIcon(AppIcons.calendar,
                    size: 18,
                    color: isDark ? AppPalette.gold : AppPalette.green),
                const SizedBox(width: 8),
                Text(
                  'المناسبات القادمة',
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppPalette.paper : AppPalette.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final item in upcoming) ...[
              _eventTile(context, isDark, item.event, item.date),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  /// ترتيب الأسبوع عندنا يبدأ بالسبت: [6,7,1,2,3,4,5].
  static int _weekdayIndex(DateTime date) => saturdayFirstWeekdayIndex(date);

  /// التاريخ الميلادي بصيغة مقروءة: «الخميس 26 ديسمبر 2026».
  String _gregorianLabel(DateTime date) {
    // date.weekday: الاثنين=1 … السبت=6 والأحد=7، وقائمتنا تبدأ بالسبت،
    // فنستخدم نفس ترتيب الأسبوع المستخدم في الشبكة بدل باقي القسمة.
    final weekday = arabicWeekdayName(date);
    return '$weekday ${date.day} ${_gregorianMonths[date.month - 1]} ${date.year}';
  }

  /// الهجري والميلادي معًا في سطر واحد.
  String _bothDates(DateTime date) {
    final hijri = HijriCalendar.instance.hijriOf(date);
    return '${_gregorianLabel(date)} — ${hijri.day} ${HijriDate.monthNames[hijri.month - 1]} ${hijri.year}هـ';
  }

  Widget _grid(BuildContext context, bool isDark, DateTime today) {
    final days = _month.days;
    if (days.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          'تعذّر حساب أيام هذا الشهر',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppText.ui,
            color: isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
          ),
        ),
      );
    }
    final firstWeekday = days.first.weekday; // 1=Mon ... 7=Sun
    const order = [6, 7, 1, 2, 3, 4, 5];
    final leading = order.indexOf(firstWeekday);
    final cells = <DateTime?>[
      ...List<DateTime?>.filled(leading, null),
      ...days,
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final rows = <List<DateTime?>>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(cells.sublist(i, i + 7));
    }
    return Column(
      children: [
        for (final row in rows)
          Row(
            children: [
              for (final day in row)
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1.15,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Container(
                        decoration: BoxDecoration(
                          color: day != null && _sameDay(day, today)
                              ? AppPalette.gold.withValues(alpha: 0.22)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: day != null && _sameDay(day, today)
                              ? Border.all(color: AppPalette.gold)
                              : null,
                        ),
                        child: day == null
                            ? const SizedBox.shrink()
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${HijriCalendar.instance.hijriOf(day).day}',
                                      style: TextStyle(
                                        fontFamily: AppText.ui,
                                        fontSize: 13,
                                        height: 1.15,
                                        fontWeight: _sameDay(day, today)
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isDark
                                            ? AppPalette.paper
                                            : AppPalette.ink,
                                      ),
                                    ),
                                    Text(
                                      '${day.day} ${_gregorianMonths[day.month - 1]}',
                                      style: TextStyle(
                                        fontFamily: AppText.ui,
                                        fontSize: 7.5,
                                        height: 1.1,
                                        color: isDark
                                            ? const Color(0xFF8FA39A)
                                            : AppPalette.inkSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _eventTile(
      BuildContext context, bool isDark, IslamicEvent event, DateTime? date) {
    final daysLeft = date == null
        ? null
        : DateTime(date.year, date.month, date.day)
            .difference(DateTime.now().year == date.year &&
                    DateTime.now().month == date.month &&
                    DateTime.now().day == date.day
                ? DateTime(date.year, date.month, date.day)
                : DateTime(DateTime.now().year, DateTime.now().month,
                    DateTime.now().day))
            .inDays;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppPalette.green : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppPalette.gold.withValues(alpha: 0.12)
              : AppPalette.green.withValues(alpha: 0.07),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppPalette.gold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '${event.hijriDay}',
                style: const TextStyle(
                  fontFamily: AppText.ui,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.gold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppPalette.paper : AppPalette.green,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date == null
                      ? 'غير متاح في نافذة الحساب'
                      : '${date.day} ${_gregorianMonths[date.month - 1]} ${date.year}'
                          '${daysLeft == null ? '' : daysLeft == 0 ? ' • اليوم' : ' • بعد $daysLeft يوم'}',
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 11,
                    color:
                        isDark ? const Color(0xFFB9C7C0) : AppPalette.inkSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.note,
                  style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 10,
                    height: 1.6,
                    color:
                        isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
