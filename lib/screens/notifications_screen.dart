import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/notification_plan.dart';
import '../data/prayer_times.dart';
import '../services/notification_service.dart';
import '../services/prayer_controller.dart';
import '../services/settings.dart';

/// شاشة واحدة لكل الإشعارات: تنبيهات الأذكار، ساعات الهدوء، الأذان لكل صلاة،
/// وتنبيهات قبل وبعد الصلاة.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final Settings _settings = Settings.instance;
  late List<int> _athkarTimes;
  late bool _athkarSound;
  late QuietHours _quiet;
  late Set<Prayer> _adhanPrayers;
  late AdhanSound _adhanSound;
  late bool _muteAdhanQuiet;
  late int _before;
  late int _after;
  int _scheduled = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
    _refreshCount();
  }

  void _reload() {
    _athkarTimes = _settings.athkarReminderMinutes;
    _athkarSound = _settings.athkarReminderSound;
    _quiet = _settings.quietHours;
    _adhanPrayers = _settings.adhanPrayers;
    _adhanSound = _settings.adhanSound;
    _muteAdhanQuiet = _settings.muteAdhanInQuietHours;
    _before = _settings.beforePrayerMinutes;
    _after = _settings.afterPrayerMinutes;
  }

  Future<void> _refreshCount() async {
    final count = await PrayerController.instance.rescheduleNotifications();
    if (!mounted) return;
    setState(() => _scheduled = count);
  }

  Future<void> _apply() async {
    setState(() => _busy = true);
    await _refreshCount();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _enableNotifications() async {
    final granted = await NotificationService.instance.requestPermissions();
    await _settings.setNotificationsAsked();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(granted
            ? 'الإشعارات اتفعّلت — هتوصلك التنبيهات في وقتها.'
            : 'الإشعارات مش مفعّلة. افتح إعدادات الجهاز واسمح بإشعارات التطبيق.'),
      ),
    );
    await _apply();
  }

  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 6, minute: 30),
      helpText: 'اختر وقت تنبيه الأذكار',
      cancelText: 'إلغاء',
      confirmText: 'تم',
    );
    if (picked == null) return;
    final minutes = picked.hour * 60 + picked.minute;
    if (_athkarTimes.contains(minutes)) return;
    setState(() => _athkarTimes = [..._athkarTimes, minutes]..sort());
    await _settings.setAthkarReminderMinutes(_athkarTimes);
    await _apply();
  }

  Future<void> _removeTime(int minutes) async {
    setState(() => _athkarTimes = [..._athkarTimes]..remove(minutes));
    await _settings.setAthkarReminderMinutes(_athkarTimes);
    await _apply();
  }

  Future<void> _pickQuiet({required bool start}) async {
    final current = start ? _quiet.startMinute : _quiet.endMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: start ? 'بداية ساعات الهدوء' : 'نهاية ساعات الهدوء',
      cancelText: 'إلغاء',
      confirmText: 'تم',
    );
    if (picked == null) return;
    final minutes = picked.hour * 60 + picked.minute;
    setState(() {
      _quiet = start
          ? _quiet.copyWith(startMinute: minutes)
          : _quiet.copyWith(endMinute: minutes);
    });
    await _settings.setQuietHours(_quiet);
    await _apply();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppPalette.gold : AppPalette.green;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات والتنبيهات'),
        actions: [
          IconButton(
            tooltip: 'تجربة الإشعار',
            onPressed: () async {
              final ok = await NotificationService.instance
                  .showTest(channelId: _adhanSound.channelId);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(ok
                    ? 'هيوصل إشعار تجريبي بعد ثانيتين.'
                    : 'تعذّر إرسال الإشعار التجريبي — تأكد من السماح بالإشعارات.'),
              ));
            },
            icon: const Icon(Icons.notifications_active_outlined),
          ),
        ],
      ),
      body: IslamicPattern(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _card(
              isDark,
              title: 'حالة الإشعارات',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _busy
                        ? 'جاري الجدولة…'
                        : 'مجدول الآن: $_scheduled إشعار للسبعة أيام القادمة',
                    style: const TextStyle(fontFamily: AppText.ui, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonal(
                          onPressed: _enableNotifications,
                          child: const Text('تفعيل الإشعارات'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _apply,
                          child: const Text('إعادة الجدولة'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _card(
              isDark,
              title: 'تنبيهات الأذكار',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'أوقات تختارها بنفسك، والتطبيق يفتح على الأذكار.',
                    style: TextStyle(fontFamily: AppText.ui, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  if (_athkarTimes.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('مفيش أوقات مضافة.',
                          style: TextStyle(fontFamily: AppText.ui, fontSize: 12)),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final minutes in _athkarTimes)
                        InputChip(
                          label: Text(formatTimeOfDay(minutes),
                              style: const TextStyle(fontFamily: AppText.ui)),
                          onDeleted: () => _removeTime(minutes),
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: const Text('وقت جديد',
                            style: TextStyle(fontFamily: AppText.ui)),
                        onPressed: _addTime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تنبيه بصوت',
                        style: TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                    subtitle: const Text('مقفول = إشعار صامت بدون صوت',
                        style: TextStyle(fontFamily: AppText.ui, fontSize: 11)),
                    value: _athkarSound,
                    activeColor: accent,
                    onChanged: (value) async {
                      setState(() => _athkarSound = value);
                      await _settings.setAthkarReminderSound(value);
                      await _apply();
                    },
                  ),
                ],
              ),
            ),
            _card(
              isDark,
              title: 'ساعات الهدوء',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'من ${formatTimeOfDay(_quiet.startMinute)} إلى ${formatTimeOfDay(_quiet.endMinute)}',
                    style: const TextStyle(
                        fontFamily: AppText.ui, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'في الفترة دي تنبيهات الأذكار والتنبيهات قبل وبعد الصلاة مش هتشتغل.',
                    style: TextStyle(fontFamily: AppText.ui, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickQuiet(start: true),
                          child: const Text('البداية'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickQuiet(start: false),
                          child: const Text('النهاية'),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('كتم الأذان في ساعات الهدوء',
                        style: TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                    subtitle: const Text(
                        'مقفول = الأذان بيصوّت في كل الصلوات حتى داخل ساعات الهدوء',
                        style: TextStyle(fontFamily: AppText.ui, fontSize: 11)),
                    value: _muteAdhanQuiet,
                    activeColor: accent,
                    onChanged: (value) async {
                      setState(() => _muteAdhanQuiet = value);
                      await _settings.setMuteAdhanInQuietHours(value);
                      await _apply();
                    },
                  ),
                ],
              ),
            ),
            _card(
              isDark,
              title: 'الأذان',
              child: Column(
                children: [
                  for (final prayer in prayerOrder)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('أذان ${prayerLabel[prayer]}',
                          style:
                              const TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                      value: _adhanPrayers.contains(prayer),
                      activeColor: accent,
                      onChanged: (value) async {
                        setState(() {
                          final updated = {..._adhanPrayers};
                          if (value) {
                            updated.add(prayer);
                          } else {
                            updated.remove(prayer);
                          }
                          _adhanPrayers = updated;
                        });
                        await _settings.setAdhanPrayers(_adhanPrayers);
                        await _apply();
                      },
                    ),
                  const Divider(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text('صوت الأذان',
                        style: TextStyle(
                            fontFamily: AppText.ui,
                            fontWeight: FontWeight.w700,
                            color: accent)),
                  ),
                  for (final sound in AdhanSound.values)
                    RadioListTile<AdhanSound>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(sound.arabic,
                          style: const TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                      value: sound,
                      groupValue: _adhanSound,
                      activeColor: accent,
                      onChanged: (value) async {
                        if (value == null) return;
                        setState(() => _adhanSound = value);
                        await _settings.setAdhanSound(value);
                        await _apply();
                      },
                    ),
                ],
              ),
            ),
            _card(
              isDark,
              title: 'قبل وبعد الصلاة',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _choiceRow(
                    label: 'تنبيه قبل الصلاة',
                    values: const [0, 5, 10, 15, 20, 30],
                    selected: _before,
                    onPick: (value) async {
                      setState(() => _before = value);
                      await _settings.setBeforePrayerMinutes(value);
                      await _apply();
                    },
                  ),
                  const SizedBox(height: 10),
                  _choiceRow(
                    label: 'تنبيه بعد الصلاة',
                    values: const [0, 5, 10, 15, 20, 30],
                    selected: _after,
                    onPick: (value) async {
                      setState(() => _after = value);
                      await _settings.setAfterPrayerMinutes(value);
                      await _apply();
                    },
                  ),
                  const SizedBox(height: 6),
                  const Text('٠ = مغلق',
                      style: TextStyle(fontFamily: AppText.ui, fontSize: 11)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'المواقيت من AlAdhan بالطريقة المصرية. لو النت وقع، التطبيق يستخدم آخر تحميل ثم الحساب المحلي.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _choiceRow({
    required String label,
    required List<int> values,
    required int selected,
    required ValueChanged<int> onPick,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 13)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          children: [
            for (final value in values)
              ChoiceChip(
                label: Text(value == 0 ? 'مغلق' : '$value د',
                    style: const TextStyle(fontFamily: AppText.ui, fontSize: 12)),
                selected: selected == value,
                onSelected: (_) => onPick(value),
              ),
          ],
        ),
      ],
    );
  }

  Widget _card(bool isDark, {required String title, required Widget child}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppPalette.gold : AppPalette.green)),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
