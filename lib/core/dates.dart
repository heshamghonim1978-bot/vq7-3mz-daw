/// أسماء أيام الأسبوع بالعربية كاملة، ومصدر واحد لكل شاشة تعرض اسم اليوم.
///
/// التقويم في التطبيق يبدأ أسبوعه بالسبت، و[Dart] يرقّم الأيام من الاثنين = 1
/// إلى الأحد = 7، فكل تحويل يمرّ من هنا بدل أن يحسب كل مكان بنفسه.
library;

/// الأسبوع بترتيب Dart: الاثنين أولًا.
const List<String> arabicWeekdaysMondayFirst = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// الأسبوع بترتيب العرض في التقويم: السبت أولًا.
const List<String> arabicWeekdaysSaturdayFirst = [
  'السبت',
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
];

/// اسم اليوم كاملًا من تاريخ ميلادي.
String arabicWeekdayName(DateTime date) =>
    arabicWeekdaysMondayFirst[date.weekday - 1];

/// موضع اليوم في صف يبدأ بالسبت (٠ = السبت … ٦ = الجمعة).
int saturdayFirstWeekdayIndex(DateTime date) =>
    const [6, 7, 1, 2, 3, 4, 5].indexOf(date.weekday);

/// اسم اليوم كاملًا عند عرض الأسبوع من السبت.
String saturdayFirstWeekdayName(DateTime date) =>
    arabicWeekdaysSaturdayFirst[saturdayFirstWeekdayIndex(date)];
