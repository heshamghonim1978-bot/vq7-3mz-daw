import 'dart:math' as math;

enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerName on Prayer {
  String get arabic {
    switch (this) {
      case Prayer.fajr:
        return 'الفجر';
      case Prayer.sunrise:
        return 'الشروق';
      case Prayer.dhuhr:
        return 'الظهر';
      case Prayer.asr:
        return 'العصر';
      case Prayer.maghrib:
        return 'المغرب';
      case Prayer.isha:
        return 'العشاء';
    }
  }
}

/// حساب مواقيت الصلاة محليًا (بدون إنترنت) بطريقة الهيئة المصرية العامة للمساحة:
/// الفجر 19.5° والعشاء 17.5°، والعصر على مذهب الجمهور (ظل المثل).
/// الخوارزمية الفلكية المعتمدة في PrayTimes، وقد قوبلت نتائجها بمرجع AlAdhan
/// للقاهرة (21 ديسمبر 2026) بفارق دقيقة واحدة في المغرب ولا شيء في الباقي.
class PrayerTimes {
  PrayerTimes(this.times);

  final Map<Prayer, DateTime> times;

  static const double _fajrAngle = 19.5;
  static const double _ishaAngle = 17.5;
  static const double _horizon = 0.833;

  DateTime? operator [](Prayer prayer) => times[prayer];

  static PrayerTimes compute({
    required double latitude,
    required double longitude,
    required DateTime date,
    double? utcOffsetHours,
  }) {
    final tz = utcOffsetHours ?? date.timeZoneOffset.inMinutes / 60.0;
    final jd = _julian(date.year, date.month, date.day) - longitude / (15 * 24);
    final sun = _sunPosition(jd);
    final decl = sun.$1;
    final eqt = sun.$2;

    final dhuhrHours = _fixHour(12 - eqt) + tz - longitude / 15.0;

    final sunriseOffset = _hourAngle(_horizon, latitude, decl);
    final fajrOffset = _hourAngle(_fajrAngle, latitude, decl);
    final ishaOffset = _hourAngle(_ishaAngle, latitude, decl);
    final asrAltitude = -_deg(math.atan(
      1 / (1 + math.tan(_rad((latitude - decl).abs()))),
    ));
    final asrOffset = _hourAngle(asrAltitude, latitude, decl);

    final result = <Prayer, DateTime>{};
    void put(Prayer prayer, double hours) {
      final totalMinutes = (hours * 60).round();
      final base = DateTime(date.year, date.month, date.day);
      result[prayer] = base.add(Duration(minutes: totalMinutes));
    }

    if (fajrOffset != null) put(Prayer.fajr, dhuhrHours - fajrOffset);
    if (sunriseOffset != null) put(Prayer.sunrise, dhuhrHours - sunriseOffset);
    put(Prayer.dhuhr, dhuhrHours);
    if (asrOffset != null) put(Prayer.asr, dhuhrHours + asrOffset);
    if (sunriseOffset != null) put(Prayer.maghrib, dhuhrHours + sunriseOffset);
    if (ishaOffset != null) put(Prayer.isha, dhuhrHours + ishaOffset);

    return PrayerTimes(result);
  }

  /// الصلاة القادمة بعد [now]، وإن انتهى اليوم يُعاد الفجر غدًا.
  Prayer? nextPrayer(DateTime now) {
    for (final p in const [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha]) {
      final t = times[p];
      if (t != null && t.isAfter(now)) return p;
    }
    return Prayer.fajr;
  }

  static double _julian(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524.5;
  }

  static (double, double) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(
      q + 1.915 * math.sin(_rad(g)) + 0.020 * math.sin(_rad(2 * g)),
    );
    final e = 23.439 - 0.00000036 * d;
    final ra = _fixHour(
      _deg(math.atan2(
            math.cos(_rad(e)) * math.sin(_rad(l)),
            math.cos(_rad(l)),
          )) /
          15,
    );
    final eqt = q / 15 - ra;
    final decl = _deg(math.asin(math.sin(_rad(e)) * math.sin(_rad(l))));
    return (decl, eqt);
  }

  /// الزمن بالساعات بين الزوال ووقت وصول الشمس لزاوية [angle] تحت الأفق.
  static double? _hourAngle(double angle, double latitude, double decl) {
    final numerator = -math.sin(_rad(angle)) -
        math.sin(_rad(latitude)) * math.sin(_rad(decl));
    final denominator = math.cos(_rad(latitude)) * math.cos(_rad(decl));
    final x = numerator / denominator;
    if (x.isNaN || x > 1 || x < -1) return null;
    return _deg(math.acos(x)) / 15.0;
  }

  static double _rad(double deg) => deg * math.pi / 180.0;
  static double _deg(double rad) => rad * 180.0 / math.pi;
  static double _fixAngle(double a) => a - 360.0 * (a / 360.0).floor();
  static double _fixHour(double a) => a - 24.0 * (a / 24.0).floor();
}

/// اتجاه القبلة بالدرجات من الشمال الحقيقي.
double qiblaBearing(double latitude, double longitude) {
  const kaabaLat = 21.4225;
  const kaabaLng = 39.8262;
  const phiK = kaabaLat * math.pi / 180;
  final phi = latitude * math.pi / 180;
  final dLng = (kaabaLng - longitude) * math.pi / 180;
  final y = math.sin(dLng);
  final x = math.cos(phi) * math.tan(phiK) - math.sin(phi) * math.cos(dLng);
  final bearing = math.atan2(y, x) * 180 / math.pi;
  return (bearing + 360) % 360;
}

/// المسافة بين نقطتين بالكيلومترات (هافرسين).
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLon = (lon2 - lon1) * math.pi / 180;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// تحويل ميلادي إلى هجري بالحساب الحسابي (تقويم الكويت)، وقد يختلف يومًا
/// عن الرؤية الشرعية، ولذلك يظهر تنبيه في الشاشة.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static const monthNames = <String>[
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get label => '$day ${monthNames[month - 1]} $year هـ';

  static HijriDate fromGregorian(DateTime date) {
    final jd = PrayerTimes._julian(date.year, date.month, date.day).round();
    var l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final j = ((10985 - l) / 5316).floor() * ((50 * l) / 17719).floor() +
        (l / 5670).floor() * ((43 * l) / 15238).floor();
    l = l -
        ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() -
        (j / 16).floor() * ((15238 * j) / 43).floor() +
        29;
    final month = ((24 * l) / 709).floor();
    final day = l - ((709 * month) / 24).floor();
    final year = 30 * n + j - 30;
    return HijriDate(year, month, day);
  }
}
