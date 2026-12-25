import 'prayer_times.dart';

/// منطق خطة الإشعارات اليومية — دوال نقية بلا أي اتصال بمكوّنات النظام،
/// عشان تتختبر بسهولة وتتأكد إن مفيش تكرار ولا تعارض مع ساعات الهدوء.
enum ReminderKind { athkar, adhan, beforePrayer, afterPrayer }

/// ساعات الهدوء: نافذة زمنية بالدقائق من منتصف الليل، وتشتغل لو عدّت منتصف الليل.
class QuietHours {
  const QuietHours({this.startMinute = 22 * 60 + 30, this.endMinute = 5 * 60});

  final int startMinute;
  final int endMinute;

  bool get isDisabled => startMinute == endMinute;

  bool contains(DateTime time) {
    if (isDisabled) return false;
    final m = time.hour * 60 + time.minute;
    if (startMinute < endMinute) return m >= startMinute && m < endMinute;
    return m >= startMinute || m < endMinute;
  }

  String get label => '${_fmt(startMinute)} — ${_fmt(endMinute)}';

  static String _fmt(int minutes) {
    final h = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  QuietHours copyWith({int? startMinute, int? endMinute}) => QuietHours(
        startMinute: startMinute ?? this.startMinute,
        endMinute: endMinute ?? this.endMinute,
      );

  Map<String, Object?> toJson() => {'start': startMinute, 'end': endMinute};

  static QuietHours fromJson(Map<String, Object?>? json) {
    if (json == null) return const QuietHours();
    return QuietHours(
      startMinute: (json['start'] as num?)?.toInt() ?? 22 * 60 + 30,
      endMinute: (json['end'] as num?)?.toInt() ?? 5 * 60,
    );
  }
}

/// صوت الأذان المختار.
enum AdhanSound { full, short, tone, silent }

extension AdhanSoundLabel on AdhanSound {
  String get arabic {
    switch (this) {
      case AdhanSound.full:
        return 'أذان كامل';
      case AdhanSound.short:
        return 'أذان مُرتَّل (قصير)';
      case AdhanSound.tone:
        return 'نغمة تنبيه';
      case AdhanSound.silent:
        return 'صامت';
    }
  }

  /// معرّف قناة الإشعارات في أندرويد (قناة لكل صوت، لأن أندرويد ما بيسمحش
  /// بتغيير صوت القناة بعد إنشائها).
  String get channelId {
    switch (this) {
      case AdhanSound.full:
        return 'adhan_full';
      case AdhanSound.short:
        return 'adhan_short';
      case AdhanSound.tone:
        return 'adhan_tone';
      case AdhanSound.silent:
        return 'adhan_silent';
    }
  }
}

/// إعدادات تُغذّي الخطة.
class PlanSettings {
  const PlanSettings({
    this.athkarMinutes = const [],
    this.athkarSound = true,
    this.quiet = const QuietHours(),
    this.adhanPrayers = const {Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha},
    this.adhanSound = AdhanSound.full,
    this.muteAdhanInQuietHours = false,
    this.beforeMinutes = 15,
    this.afterMinutes = 0,
  });

  final List<int> athkarMinutes;
  final bool athkarSound;
  final QuietHours quiet;
  final Set<Prayer> adhanPrayers;
  final AdhanSound adhanSound;
  final bool muteAdhanInQuietHours;
  final int beforeMinutes;
  final int afterMinutes;

  PlanSettings copyWith({
    List<int>? athkarMinutes,
    bool? athkarSound,
    QuietHours? quiet,
    Set<Prayer>? adhanPrayers,
    AdhanSound? adhanSound,
    bool? muteAdhanInQuietHours,
    int? beforeMinutes,
    int? afterMinutes,
  }) =>
      PlanSettings(
        athkarMinutes: athkarMinutes ?? this.athkarMinutes,
        athkarSound: athkarSound ?? this.athkarSound,
        quiet: quiet ?? this.quiet,
        adhanPrayers: adhanPrayers ?? this.adhanPrayers,
        adhanSound: adhanSound ?? this.adhanSound,
        muteAdhanInQuietHours: muteAdhanInQuietHours ?? this.muteAdhanInQuietHours,
        beforeMinutes: beforeMinutes ?? this.beforeMinutes,
        afterMinutes: afterMinutes ?? this.afterMinutes,
      );
}

/// إشعار واحد مخطَّط.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.kind,
    required this.when,
    required this.title,
    required this.body,
    required this.channelId,
    required this.playSound,
  });

  final int id;
  final ReminderKind kind;
  final DateTime when;
  final String title;
  final String body;
  final String channelId;
  final bool playSound;
}

/// معرّفات ثابتة لكل نوع، عشان إعادة الجدولة تستبدل القديم بدل ما تكرّره.
class NotificationIds {
  static const int athkarBase = 1000; // 1000..1099
  static const int adhanBase = 2000; // 2000..2099
  static const int beforeBase = 3000; // 3000..3099
  static const int afterBase = 4000; // 4000..4099
  static const int athkarChannelSlot = 15; // أقصى عدد تنبيهات أذكار في اليوم
  static const int slotsPerDay = 20; // مساحة المعرّفات لكل يوم
  static const int maxDaysAhead = 7;
}

const Map<Prayer, String> prayerLabel = {
  Prayer.fajr: 'الفجر',
  Prayer.dhuhr: 'الظهر',
  Prayer.asr: 'العصر',
  Prayer.maghrib: 'المغرب',
  Prayer.isha: 'العشاء',
};

const List<Prayer> prayerOrder = [
  Prayer.fajr,
  Prayer.dhuhr,
  Prayer.asr,
  Prayer.maghrib,
  Prayer.isha,
];

/// يبني خطة يوم كامل. الدالة نقية: نفس المدخلات تعطي نفس المخرجات،
/// وكل إشعار له معرّف فريد.
List<PlannedNotification> buildDailyPlan({
  required DateTime day,
  required Map<Prayer, DateTime> times,
  required PlanSettings settings,
  int dayIndex = 0,
  String athkarTitle = 'أذكار',
  String athkarBody = 'وقت أذكارك — افتح التطبيق واقرأ وردك',
}) {
  final plan = <PlannedNotification>[];
  final usedIds = <int>{};

  void add(PlannedNotification n) {
    if (usedIds.add(n.id)) plan.add(n);
  }

  // ١) تنبيهات الأذكار: مرة واحدة لكل وقت، ومن غير تكرار.
  final minutes = <int>{};
  for (final m in settings.athkarMinutes) {
    if (m < 0 || m >= 24 * 60) continue;
    minutes.add(m);
  }
  final sorted = minutes.toList()..sort();
  for (var i = 0; i < sorted.length && i < NotificationIds.athkarChannelSlot; i++) {
    final m = sorted[i];
    final when = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
    if (settings.quiet.contains(when)) continue; // احترام ساعات الهدوء
    add(PlannedNotification(
      id: NotificationIds.athkarBase + dayIndex * NotificationIds.slotsPerDay + i,
      kind: ReminderKind.athkar,
      when: when,
      title: athkarTitle,
      body: athkarBody,
      channelId: settings.athkarSound ? 'athkar_sound' : 'athkar_silent',
      playSound: settings.athkarSound,
    ));
  }

  // ٢) الأذان لكل صلاة مفعّلة.
  for (final prayer in prayerOrder) {
    final at = times[prayer];
    if (at == null) continue;
    if (!settings.adhanPrayers.contains(prayer)) continue;
    final muted = settings.muteAdhanInQuietHours && settings.quiet.contains(at);
    final silent = muted || settings.adhanSound == AdhanSound.silent;
    add(PlannedNotification(
      id: NotificationIds.adhanBase + dayIndex * NotificationIds.slotsPerDay + prayer.index,
      kind: ReminderKind.adhan,
      when: at,
      title: 'أذان ${prayerLabel[prayer]}',
      body: 'حان وقت صلاة ${prayerLabel[prayer]} — الله أكبر',
      channelId: silent ? AdhanSound.silent.channelId : settings.adhanSound.channelId,
      playSound: !silent,
    ));

    // ٣) تنبيه قبل الصلاة.
    if (settings.beforeMinutes > 0) {
      final before = at.subtract(Duration(minutes: settings.beforeMinutes));
      if (!settings.quiet.contains(before)) {
        add(PlannedNotification(
          id: NotificationIds.beforeBase + dayIndex * NotificationIds.slotsPerDay + prayer.index,
          kind: ReminderKind.beforePrayer,
          when: before,
          title: 'قبل ${prayerLabel[prayer]} بـ${settings.beforeMinutes} دقيقة',
          body: 'استعد لصلاة ${prayerLabel[prayer]}',
          channelId: 'reminders',
          playSound: true,
        ));
      }
    }

    // ٤) تنبيه بعد الصلاة.
    if (settings.afterMinutes > 0) {
      final after = at.add(Duration(minutes: settings.afterMinutes));
      if (!settings.quiet.contains(after)) {
        add(PlannedNotification(
          id: NotificationIds.afterBase + dayIndex * NotificationIds.slotsPerDay + prayer.index,
          kind: ReminderKind.afterPrayer,
          when: after,
          title: 'بعد صلاة ${prayerLabel[prayer]}',
          body: 'أذكار ما بعد الصلاة — سبحان الله، الحمد لله، الله أكبر',
          channelId: 'reminders',
          playSound: true,
        ));
      }
    }
  }

  plan.sort((a, b) => a.when.compareTo(b.when));
  return plan;
}

/// يحوّل "HH:mm" إلى دقائق، ويرجع null لو النص غير صالح.
int? parseTimeOfDay(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return h * 60 + m;
}

String formatTimeOfDay(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}
