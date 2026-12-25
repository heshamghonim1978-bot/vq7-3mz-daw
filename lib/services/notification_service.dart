import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/notification_plan.dart';

/// غلاف حول إشعارات أندرويد: قنوات، أذونات، وجدولة الخطة اليومية.
/// كل شيء داخل try/catch: لو الإشعارات مش متاحة، التطبيق يفضل شغال.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _available = false;
  String? _lastError;
  int _scheduled = 0;

  bool get available => _available;
  int get scheduledCount => _scheduled;
  String? get lastError => _lastError;

  static const _channels = <String, String>{
    'athkar_sound': 'تنبيهات الأذكار (بصوت)',
    'athkar_silent': 'تنبيهات الأذكار (صامتة)',
    'adhan_full': 'الأذان — أذان كامل',
    'adhan_short': 'الأذان — أذان مُرتَّل',
    'adhan_tone': 'الأذان — نغمة تنبيه',
    'adhan_silent': 'الأذان — صامت',
    'reminders': 'تنبيهات قبل وبعد الصلاة',
  };

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      tzdata.initializeTimeZones();
      await _setLocalTimezone();

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);
      await _plugin.initialize(settings);
      await _createChannels();
      _available = true;
    } catch (error) {
      _available = false;
      _lastError = error.toString();
      debugPrint('NotificationService.init failed: $error');
    }
  }

  /// يختار منطقة زمنية من قاعدة بيانات timezone تطابق فرق التوقيت الحالي
  /// وفرق التوقيت بعد ستة أشهر (عشان فروق التوقيت الصيفي) — بدون أي إضافة
  /// خارجية. لو مفيش تطابق كامل، يستخدم أول تطابق حالي، وإلا القاهرة.
  Future<void> _setLocalTimezone() async {
    try {
      final now = DateTime.now();
      final other = now.add(const Duration(days: 180));
      tz.Location? exact;
      tz.Location? sameNow;
      for (final location in tz.timeZoneDatabase.locations.values) {
        final offsetNow = tz.TZDateTime.from(now, location).timeZoneOffset;
        if (offsetNow != now.timeZoneOffset) continue;
        sameNow ??= location;
        final offsetOther = tz.TZDateTime.from(other, location).timeZoneOffset;
        if (offsetOther == other.timeZoneOffset) {
          exact = location;
          break;
        }
      }
      tz.setLocalLocation(exact ?? sameNow ?? tz.getLocation('Africa/Cairo'));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
  }

  Future<void> _createChannels() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final entry in _channels.entries) {
      final id = entry.key;
      final isAdhan = id.startsWith('adhan_');
      final silent = id.endsWith('_silent');
      AndroidNotificationSound? sound;
      if (!silent) {
        if (id == 'adhan_full') {
          sound = const RawResourceAndroidNotificationSound('adhan_full');
        } else if (id == 'adhan_short') {
          sound = const RawResourceAndroidNotificationSound('adhan_short');
        }
      }
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          id,
          entry.value,
          description: entry.value,
          importance: silent
              ? Importance.low
              : (isAdhan ? Importance.max : Importance.high),
          playSound: !silent,
          sound: sound,
          enableVibration: !silent,
        ),
      );
    }
  }

  /// يطلب أذونات الإشعارات والتنبيهات الدقيقة (أندرويد ١٣+).
  Future<bool> requestPermissions() async {
    await init();
    if (!_available) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;
      final granted = await android.requestNotificationsPermission() ?? false;
      await android.requestExactAlarmsPermission();
      return granted;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
  }

  /// يلغي كل الإشعارات المخطَّطة ويثبّت الخطة الجديدة.
  Future<int> applyPlan(List<PlannedNotification> plan) async {
    await init();
    if (!_available) return 0;
    try {
      await _plugin.cancelAll();
      final now = tz.TZDateTime.now(tz.local);
      var count = 0;
      for (final item in plan) {
        final when = tz.TZDateTime.from(item.when, tz.local);
        if (!when.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          item.id,
          item.title,
          item.body,
          when,
          _details(item),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: '${item.kind.name}:${item.id}',
        );
        count++;
      }
      _scheduled = count;
      return count;
    } catch (error) {
      _lastError = error.toString();
      debugPrint('NotificationService.applyPlan failed: $error');
      return 0;
    }
  }

  NotificationDetails _details(PlannedNotification item) {
    final isAdhan = item.kind == ReminderKind.adhan;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        item.channelId,
        _channels[item.channelId] ?? item.channelId,
        channelDescription: _channels[item.channelId] ?? item.channelId,
        importance: item.playSound
            ? (isAdhan ? Importance.max : Importance.high)
            : Importance.low,
        priority: item.playSound ? Priority.high : Priority.low,
        playSound: item.playSound,
        enableVibration: item.playSound,
        category: isAdhan
            ? AndroidNotificationCategory.alarm
            : AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(item.body),
      ),
    );
  }

  /// يبعت إشعار تجريبي بعد ثانيتين — للتأكد إن الأذن شغال والصوت مسموع.
  Future<bool> showTest({String channelId = 'adhan_full'}) async {
    await init();
    if (!_available) return false;
    try {
      final when = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 2));
      await _plugin.zonedSchedule(
        9999,
        'تجربة الأذان',
        'لو سمعت الصوت، الإشعارات شغالة تمام.',
        when,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            _channels[channelId] ?? channelId,
            channelDescription: 'إشعار تجريبي',
            importance: Importance.max,
            priority: Priority.high,
            playSound: channelId != 'adhan_silent',
            category: AndroidNotificationCategory.alarm,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      return true;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
      _scheduled = 0;
    } catch (_) {
      // تجاهل
    }
  }
}
