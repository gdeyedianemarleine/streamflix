import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class MyListService {
  static const String _myListKey = 'waveflix_my_list_ids';
  static const String _progressKey = 'waveflix_watch_progress';

  Future<Set<String>> loadMyListIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_myListKey) ?? const []).toSet();
  }

  Future<void> saveMyListIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_myListKey, ids.toList());
  }

  Future<Map<String, double>> loadWatchProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    if (raw == null || raw.isEmpty) return {};

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((key, value) => MapEntry(key, (value as num).toDouble()));
    } catch (_) {
      return {};
    }
  }

  Future<void> saveWatchProgress(Map<String, double> progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, jsonEncode(progress));
  }
}
