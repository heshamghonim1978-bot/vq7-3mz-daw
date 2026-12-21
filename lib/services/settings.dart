import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// تخزين محلي بسيط لكل ما يحتاجه التطبيق: الوضع الليلي، آخر موضع قراءة،
/// العلامات المرجعية، الإذاعات المفضلة، وعدّاد التسبيح اليومي.
class Settings {
  Settings._(this._prefs);

  static Settings? _instance;
  final SharedPreferences _prefs;

  static Settings get instance {
    final s = _instance;
    if (s == null) {
      throw StateError('Settings.load() must be awaited before use');
    }
    return s;
  }

  static Future<Settings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return _instance ??= Settings._(prefs);
  }

  static const _kThemeMode = 'theme_mode';
  static const _kLastSurah = 'last_surah';
  static const _kLastAyah = 'last_ayah';
  static const _kBookmarks = 'bookmarks';
  static const _kFavorites = 'favorite_stations';
  static const _kTasbihDay = 'tasbih_day';
  static const _kTasbihCount = 'tasbih_count';
  static const _kTasbihGoal = 'tasbih_goal';

  ThemeModeKey get themeMode =>
      ThemeModeKey.values[_prefs.getInt(_kThemeMode) ?? 0];

  Future<void> setThemeMode(ThemeModeKey mode) =>
      _prefs.setInt(_kThemeMode, mode.index);

  int get lastSurah => _prefs.getInt(_kLastSurah) ?? 1;
  int get lastAyah => _prefs.getInt(_kLastAyah) ?? 1;

  Future<void> savePosition(int surah, int ayah) async {
    await _prefs.setInt(_kLastSurah, surah);
    await _prefs.setInt(_kLastAyah, ayah);
  }

  List<String> get bookmarks => _prefs.getStringList(_kBookmarks) ?? const [];

  Future<bool> toggleBookmark(int surah, int ayah) async {
    final key = '$surah:$ayah';
    final list = [...bookmarks];
    final added = !list.contains(key);
    if (added) {
      list.add(key);
    } else {
      list.remove(key);
    }
    await _prefs.setStringList(_kBookmarks, list);
    return added;
  }

  Set<int> get favoriteStations {
    final raw = _prefs.getString(_kFavorites);
    if (raw == null || raw.isEmpty) return <int>{};
    final decoded = jsonDecode(raw);
    if (decoded is! List) return <int>{};
    return decoded.whereType<num>().map((e) => e.toInt()).toSet();
  }

  Future<void> toggleFavoriteStation(int id) async {
    final set = favoriteStations;
    if (!set.remove(id)) set.add(id);
    await _prefs.setString(_kFavorites, jsonEncode(set.toList()));
  }

  int get tasbihCount {
    final today = _todayKey();
    return _prefs.getString(_kTasbihDay) == today ? _prefs.getInt(_kTasbihCount) ?? 0 : 0;
  }

  int get tasbihGoal => _prefs.getInt(_kTasbihGoal) ?? 100;

  Future<void> setTasbihGoal(int goal) => _prefs.setInt(_kTasbihGoal, goal);

  Future<void> setTasbihCount(int value) async {
    await _prefs.setString(_kTasbihDay, _todayKey());
    await _prefs.setInt(_kTasbihCount, value);
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }
}

enum ThemeModeKey { system, light, dark }
