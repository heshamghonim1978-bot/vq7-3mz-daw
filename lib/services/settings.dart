import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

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

  int? _getInt(String key) => _prefs?.getInt(key) ?? (_memory[key] as int?);
  String? _getString(String key) =>
      _prefs?.getString(key) ?? (_memory[key] as String?);
  List<String> _getStringList(String key) =>
      _prefs?.getStringList(key) ?? ((_memory[key] as List?)?.cast<String>() ?? const []);

  Future<void> _setInt(String key, int value) async {
    _memory[key] = value;
    await _prefs?.setInt(key, value);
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

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }
}

enum ThemeModeKey { system, light, dark }
