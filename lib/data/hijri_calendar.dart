import 'prayer_times.dart';

/// مناسبة إسلامية بتاريخ هجري ثابت.
class IslamicEvent {
  const IslamicEvent({
    required this.title,
    required this.hijriMonth,
    required this.hijriDay,
    required this.note,
  });

  final String title;
  final int hijriMonth;
  final int hijriDay;
  final String note;
}

const List<IslamicEvent> kIslamicEvents = [
  IslamicEvent(
    title: 'أول رمضان',
    hijriMonth: 9,
    hijriDay: 1,
    note: 'بداية شهر الصيام.',
  ),
  IslamicEvent(
    title: 'العشر الأواخر من رمضان',
    hijriMonth: 9,
    hijriDay: 21,
    note: 'أفضل ليالي السنة، وفيها ليلة القدر.',
  ),
  IslamicEvent(
    title: 'ليلة القدر (المرجّحة)',
    hijriMonth: 9,
    hijriDay: 27,
    note: 'ليلة القدر غير محددة، وأرجى الليالي ليلة السابع والعشرين.',
  ),
  IslamicEvent(
    title: 'عيد الفطر',
    hijriMonth: 10,
    hijriDay: 1,
    note: 'أول أيام شوال.',
  ),
  IslamicEvent(
    title: 'يوم عرفة',
    hijriMonth: 12,
    hijriDay: 9,
    note: 'أعظم أيام الحج، وصيامه يكفّر سنتين.',
  ),
  IslamicEvent(
    title: 'عيد الأضحى',
    hijriMonth: 12,
    hijriDay: 10,
    note: 'أول أيام النحر.',
  ),
  IslamicEvent(
    title: 'رأس السنة الهجرية',
    hijriMonth: 1,
    hijriDay: 1,
    note: 'أول محرم.',
  ),
  IslamicEvent(
    title: 'عاشوراء',
    hijriMonth: 1,
    hijriDay: 10,
    note: 'صيامه يكفّر سنة ماضية.',
  ),
  IslamicEvent(
    title: 'المولد النبوي',
    hijriMonth: 3,
    hijriDay: 12,
    note: 'ذكرى مولد النبي ﷺ عند من يحييها.',
  ),
];

class HijriMonth {
  const HijriMonth(this.year, this.month, this.days);

  final int year;
  final int month;
  final List<DateTime> days;

  String get label => '${HijriDate.monthNames[month - 1]} $year هـ';
}

/// فهرس بسيط يحوّل بين الهجري والميلادي بالحساب الفلكي نفسه المستخدم في التطبيق.
class HijriCalendar {
  HijriCalendar._();
  static final HijriCalendar instance = HijriCalendar._();

  final Map<String, List<DateTime>> _months = {};
  final Map<String, HijriDate> _byDay = {};

  static String _dayKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

  HijriDate hijriOf(DateTime date) {
    final key = _dayKey(date);
    return _byDay.putIfAbsent(
      key,
      () => HijriDate.fromGregorian(DateTime(date.year, date.month, date.day)),
    );
  }

  /// أيام شهر هجري معيّن بالتواريخ الميلادية.
  HijriMonth month(int year, int month) {
    final key = '$year-$month';
    final cached = _months[key];
    if (cached != null) return HijriMonth(year, month, cached);

    final today = DateTime.now();
    final days = <DateTime>[];
    // نبحث في نافذة سنة حول اليوم الحالي، وهي كافية للتنقل العادي.
    var cursor = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 420));
    final end = DateTime(today.year, today.month, today.day).add(const Duration(days: 420));
    while (cursor.isBefore(end)) {
      final h = hijriOf(cursor);
      if (h.year == year && h.month == month) days.add(cursor);
      cursor = cursor.add(const Duration(days: 1));
    }
    _months[key] = days;
    return HijriMonth(year, month, days);
  }

  /// أقرب تاريخ ميلادي لمناسبة هجرية قادمة.
  DateTime? nextOccurrence(IslamicEvent event) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final current = hijriOf(todayDate);
    for (var year = current.year; year <= current.year + 2; year++) {
      final month = month(year, event.hijriMonth);
      if (month.days.isEmpty) continue;
      final dayIndex = event.hijriDay - 1;
      if (dayIndex >= month.days.length) continue;
      final date = month.days[dayIndex];
      if (!date.isBefore(todayDate)) return date;
    }
    return null;
  }
}
