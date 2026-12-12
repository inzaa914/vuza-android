import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vuza_models.dart';

class StorageService {
  static const _settingsKey = 'vuza_api_settings_v1';
  static const _historyKey = 'vuza_video_history_v1';
  static const _onboardedKey = 'vuza_onboarded_v1';

  Future<bool> isOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardedKey) ?? false;
  }

  Future<void> setOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardedKey, true);
  }

  Future<ApiSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return ApiSettings();
    try {
      return ApiSettings.decode(raw);
    } catch (_) {
      return ApiSettings();
    }
  }

  Future<void> saveSettings(ApiSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, settings.encode());
  }

  Future<List<VideoHistoryItem>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => VideoHistoryItem.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addHistoryItem(VideoHistoryItem item) async {
    final history = await loadHistory();
    history.insert(0, item);
    if (history.length > 50) history.removeRange(50, history.length);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(history.map((e) => e.toJson()).toList()),
    );
  }
}
