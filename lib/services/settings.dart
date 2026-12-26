import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/notification_plan.dart';
import '../data/prayer_times.dart';

/// تخزين محلي بسيط. لو تعذّر الوصول إلى SharedPreferences، يعمل التطبيق
/// بذاكرة مؤقتة داخل الجلسة بدل أن يتوقف.
class Settings {
  Settings._(this._prefs);

  static Settings? _instance;
  static final Map<String, Object?> _memory = {};

  final SharedPreferences? _prefs;

  static Settings get instance => _instance ??= Settings._(null);

  static Future<Settings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _instance = Settings._(prefs);
    } catch (_) {
      return _instance = Settings._(null);
    }
  }

  static const _kThemeMode = 'theme_mode';
  static const _kLastSurah = 'last_surah';
  static const _kLastAyah = 'last_ayah';
  static const _kBookmarks = 'bookmarks';
  static const _kFavorites = 'favorite_stations';
  static const _kTasbihDay = 'tasbih_day';
  static const _kTasbihCount = 'tasbih_count';
  static const _kTasbihGoal = 'tasbih_goal';
  static const _kHadithBookmarks = 'hadith_bookmarks';
  static const _kReciterId = 'reciter_id';
  static const _kMoshafId = 'moshaf_id';
  static const _kReciterName = 'reciter_name';
  static const _kAthkarTimes = 'athkar_reminder_times';
  static const _kAthkarSound = 'athkar_reminder_sound';
  static const _kQuietHours = 'quiet_hours';
  static const _kAdhanPrayers = 'adhan_prayers';
  static const _kAdhanSound = 'adhan_sound';
  static const _kMuteAdhanQuiet = 'adhan_mute_quiet';
  static const _kBeforeMinutes = 'prayer_before_minutes';
  static const _kAfterMinutes = 'prayer_after_minutes';
  static const _kCustomAdhkar = 'custom_adhkar';
  static const _kAdhkarFavorites = 'adhkar_favorites';
  static const _kAutoScroll = 'adhkar_auto_scroll';
  static const _kNotificationsAsked = 'notifications_asked';
  static const _kHifzMemorized = 'hifz_memorized';
  static const _kHifzRepeat = 'hifz_repeat';
  static const _kHifzPause = 'hifz_pause_seconds';
  static const _kHifzSpeed = 'hifz_speed';
  static const _kHifzHide = 'hifz_hide_text';
  static const _kHifzReciter = 'hifz_reciter';
  static const _kRiwaya = 'quran_riwaya';

  /// الانتقال التلقائي للذكر اللي بعده لما العدّاد يخلص (مفعّل افتراضيًا).
  bool get adhkarAutoAdvance => _getBool('adhkar_auto_advance') ?? true;

  Future<void> setAdhkarAutoAdvance(bool value) async {
    await _setBool('adhkar_auto_advance', value);
  }

  /// نسخة ترقيم أبواب الأذكار. تغيّرت لما رُتّبت الأبواب على ترتيب «حصن
  /// المسلم» المطبوع، فالتقدّم المحفوظ بالترقيم القديم يخصّ أبوابًا أخرى.
  static const int adhkarOrderVersion = 2;
  static const _kAdhkarOrderVersion = 'adhkar_order_version';

  /// تقدّم كل باب: رقم الباب → المتبقي من كل ذكر.
  Map<String, List<int>> get adhkarProgress {
    final savedVersion = _prefs?.getInt(_kAdhkarOrderVersion) ?? 0;
    if (savedVersion < adhkarOrderVersion) return const {};
    final raw = _getString('adhkar_progress');
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(
          key, (value as List).map((e) => (e as num).toInt()).toList()));
    } catch (_) {
      return const {};
    }
  }

  Future<void> saveAdhkarProgress(int chapterId, List<int> remaining) async {
    await _prefs?.setInt(_kAdhkarOrderVersion, adhkarOrderVersion);
    final all = Map<String, List<int>>.from(adhkarProgress);
    all['$chapterId'] = remaining;
    await _setString('adhkar_progress', jsonEncode(all));
  }

  /// المدينة المختارة يدويًا (اسمها)، أو null لو بنستخدم موقع الجهاز.
  String? get manualCity => _getString('manual_city');

  Future<void> setManualCity(String? city) async {
    if (city == null) {
      await _removeString('manual_city');
    } else {
      await _setString('manual_city', city);
    }
  }

  bool? _getBool(String key) => _prefs?.getBool(key) ?? (_memory[key] as bool?);

  Future<void> _setBool(String key, bool value) async {
    _memory[key] = value;
    await _prefs?.setBool(key, value);
  }

  int? _getInt(String key) => _prefs?.getInt(key) ?? (_memory[key] as int?);
  String? _getString(String key) =>
      _prefs?.getString(key) ?? (_memory[key] as String?);
  List<String> _getStringList(String key) =>
      _prefs?.getStringList(key) ?? ((_memory[key] as List?)?.cast<String>() ?? const []);

  Future<void> _setInt(String key, int value) async {
    _memory[key] = value;
    await _prefs?.setInt(key, value);
  }

  Future<void> _removeString(String key) async {
    _memory.remove(key);
    await _prefs?.remove(key);
  }

  Future<void> _setString(String key, String value) async {
    _memory[key] = value;
    await _prefs?.setString(key, value);
  }

  Future<void> _setStringList(String key, List<String> value) async {
    _memory[key] = value;
    await _prefs?.setStringList(key, value);
  }

  ThemeModeKey get themeMode {
    final index = _getInt(_kThemeMode) ?? 0;
    if (index < 0 || index >= ThemeModeKey.values.length) return ThemeModeKey.system;
    return ThemeModeKey.values[index];
  }

  Future<void> setThemeMode(ThemeModeKey mode) => _setInt(_kThemeMode, mode.index);

  int get lastSurah => _getInt(_kLastSurah) ?? 1;
  int get lastAyah => _getInt(_kLastAyah) ?? 1;

  Future<void> savePosition(int surah, int ayah) async {
    await _setInt(_kLastSurah, surah);
    await _setInt(_kLastAyah, ayah);
  }

  List<String> get bookmarks => _getStringList(_kBookmarks);

  Future<bool> toggleBookmark(int surah, int ayah) async {
    final key = '$surah:$ayah';
    final list = [...bookmarks];
    final added = !list.contains(key);
    if (added) {
      list.add(key);
    } else {
      list.remove(key);
    }
    await _setStringList(_kBookmarks, list);
    return added;
  }

  int get reciterId => _getInt(_kReciterId) ?? 0;
  int get moshafId => _getInt(_kMoshafId) ?? 0;
  String get reciterName => _getString(_kReciterName) ?? 'عبد الباسط عبد الصمد';

  Future<void> setReciter({required int reciterId, required int moshafId, required String name}) async {
    await _setInt(_kReciterId, reciterId);
    await _setInt(_kMoshafId, moshafId);
    await _setString(_kReciterName, name);
  }

  List<String> get hadithBookmarks => _getStringList(_kHadithBookmarks);

  Future<bool> toggleHadithBookmark(String key) async {
    final list = [...hadithBookmarks];
    final added = !list.contains(key);
    if (added) {
      list.add(key);
    } else {
      list.remove(key);
    }
    await _setStringList(_kHadithBookmarks, list);
    return added;
  }

  Set<int> get favoriteStations {
    final raw = _getString(_kFavorites);
    if (raw == null || raw.isEmpty) return <int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <int>{};
      return decoded.whereType<num>().map((e) => e.toInt()).toSet();
    } catch (_) {
      return <int>{};
    }
  }

  Future<void> toggleFavoriteStation(int id) async {
    final set = favoriteStations;
    if (!set.remove(id)) set.add(id);
    await _setString(_kFavorites, jsonEncode(set.toList()));
  }

  int get tasbihCount {
    final today = _todayKey();
    return _getString(_kTasbihDay) == today ? _getInt(_kTasbihCount) ?? 0 : 0;
  }

  int get tasbihGoal => _getInt(_kTasbihGoal) ?? 100;

  Future<void> setTasbihGoal(int goal) => _setInt(_kTasbihGoal, goal);

  Future<void> setTasbihCount(int value) async {
    await _setString(_kTasbihDay, _todayKey());
    await _setInt(_kTasbihCount, value);
  }

  // ---------- إشعارات الأذكار والصلاة ----------

  /// أوقات تنبيهات الأذكار كدقائق من منتصف الليل.
  List<int> get athkarReminderMinutes {
    final raw = _getStringList(_kAthkarTimes);
    final out = <int>[];
    for (final item in raw) {
      final parsed = parseTimeOfDay(item);
      if (parsed != null) out.add(parsed);
    }
    out.sort();
    return out;
  }

  Future<void> setAthkarReminderMinutes(List<int> minutes) async {
    final unique = minutes.where((m) => m >= 0 && m < 24 * 60).toSet().toList()..sort();
    await _setStringList(
        _kAthkarTimes, unique.map(formatTimeOfDay).toList(growable: false));
  }

  bool get athkarReminderSound => _getInt(_kAthkarSound) != 0;

  Future<void> setAthkarReminderSound(bool value) =>
      _setInt(_kAthkarSound, value ? 1 : 0);

  QuietHours get quietHours {
    final raw = _getString(_kQuietHours);
    if (raw == null || raw.isEmpty) return const QuietHours();
    try {
      return QuietHours.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return const QuietHours();
    }
  }

  Future<void> setQuietHours(QuietHours hours) =>
      _setString(_kQuietHours, jsonEncode(hours.toJson()));

  Set<Prayer> get adhanPrayers {
    final raw = _getStringList(_kAdhanPrayers);
    if (raw.isEmpty) {
      return {Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha};
    }
    final out = <Prayer>{};
    for (final name in raw) {
      for (final prayer in Prayer.values) {
        if (prayer.name == name) out.add(prayer);
      }
    }
    return out;
  }

  Future<void> setAdhanPrayers(Set<Prayer> prayers) => _setStringList(
      _kAdhanPrayers, prayers.map((p) => p.name).toList(growable: false));

  AdhanSound get adhanSound {
    final raw = _getString(_kAdhanSound);
    for (final sound in AdhanSound.values) {
      if (sound.name == raw) return sound;
    }
    return AdhanSound.full;
  }

  Future<void> setAdhanSound(AdhanSound sound) => _setString(_kAdhanSound, sound.name);

  bool get muteAdhanInQuietHours => _getInt(_kMuteAdhanQuiet) == 1;

  Future<void> setMuteAdhanInQuietHours(bool value) =>
      _setInt(_kMuteAdhanQuiet, value ? 1 : 0);

  int get beforePrayerMinutes => _getInt(_kBeforeMinutes) ?? 15;

  Future<void> setBeforePrayerMinutes(int minutes) =>
      _setInt(_kBeforeMinutes, minutes.clamp(0, 120));

  int get afterPrayerMinutes => _getInt(_kAfterMinutes) ?? 0;

  Future<void> setAfterPrayerMinutes(int minutes) =>
      _setInt(_kAfterMinutes, minutes.clamp(0, 120));

  bool get notificationsAsked => _getInt(_kNotificationsAsked) == 1;

  Future<void> setNotificationsAsked() => _setInt(_kNotificationsAsked, 1);

  PlanSettings get planSettings => PlanSettings(
        athkarMinutes: athkarReminderMinutes,
        athkarSound: athkarReminderSound,
        quiet: quietHours,
        adhanPrayers: adhanPrayers,
        adhanSound: adhanSound,
        muteAdhanInQuietHours: muteAdhanInQuietHours,
        beforeMinutes: beforePrayerMinutes,
        afterMinutes: afterPrayerMinutes,
      );

  // ---------- أذكار مخصصة ومفضلة ----------

  List<Map<String, String>> get customAdhkar {
    final raw = _getString(_kCustomAdhkar);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => {
                'title': (e['title'] ?? '').toString(),
                'text': (e['text'] ?? '').toString(),
              })
          .where((e) => e['text']!.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> addCustomDhikr({required String title, required String text}) async {
    final list = [...customAdhkar, {'title': title, 'text': text}];
    await _setString(_kCustomAdhkar, jsonEncode(list));
  }

  Future<void> removeCustomDhikr(int index) async {
    final list = [...customAdhkar];
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    await _setString(_kCustomAdhkar, jsonEncode(list));
  }

  Set<String> get adhkarFavorites => _getStringList(_kAdhkarFavorites).toSet();

  Future<bool> toggleAdhkarFavorite(String id) async {
    final set = adhkarFavorites;
    final added = !set.remove(id);
    if (added) set.add(id);
    await _setStringList(_kAdhkarFavorites, set.toList(growable: false));
    return added;
  }

  // ---------- الحفظ والمراجعة ----------

  Map<String, List<int>> get _hifzMap {
    final raw = _getString(_kHifzMemorized);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final out = <String, List<int>>{};
      decoded.forEach((key, value) {
        if (value is List) {
          out['$key'] = value.whereType<num>().map((e) => e.toInt()).toList();
        }
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  Set<int> hifzMemorized(int surah) =>
      (_hifzMap['$surah'] ?? const <int>[]).toSet();

  int hifzCount(int surah) => hifzMemorized(surah).length;

  Future<bool> toggleHifzMemorized(int surah, int ayah) async {
    final map = _hifzMap;
    final list = {...(map['$surah'] ?? const <int>[])};
    final added = !list.remove(ayah);
    if (added) list.add(ayah);
    final sorted = list.toList()..sort();
    if (sorted.isEmpty) {
      map.remove('$surah');
    } else {
      map['$surah'] = sorted;
    }
    await _setString(_kHifzMemorized, jsonEncode(map));
    return added;
  }

  int get hifzRepeat => _getInt(_kHifzRepeat) ?? 3;

  Future<void> setHifzRepeat(int value) => _setInt(_kHifzRepeat, value.clamp(1, 20));

  int get hifzPauseSeconds => _getInt(_kHifzPause) ?? 2;

  Future<void> setHifzPauseSeconds(int value) =>
      _setInt(_kHifzPause, value.clamp(0, 20));

  double get hifzSpeed {
    final raw = _getInt(_kHifzSpeed);
    if (raw == null) return 1.0;
    return raw / 100.0;
  }

  Future<void> setHifzSpeed(double value) =>
      _setInt(_kHifzSpeed, (value * 100).round());

  bool get hifzHideText => _getInt(_kHifzHide) == 1;

  Future<void> setHifzHideText(bool value) => _setInt(_kHifzHide, value ? 1 : 0);

  String get hifzReciter => _getString(_kHifzReciter) ?? 'عبد الباسط عبد الصمد (مرتل)';

  Future<void> setHifzReciter(String value) => _setString(_kHifzReciter, value);

  /// الرواية المعروضة: hafs (الافتراضية) أو warsh أو qalun أو duri.
  String get riwaya => _getString(_kRiwaya) ?? 'hafs';

  Future<void> setRiwaya(String id) => _setString(_kRiwaya, id);

  bool get autoScrollEnabled => _getInt(_kAutoScroll) == 1;

  Future<void> setAutoScrollEnabled(bool value) =>
      _setInt(_kAutoScroll, value ? 1 : 0);

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }
}

enum ThemeModeKey { system, light, dark }
