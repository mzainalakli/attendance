import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Penyimpanan pengaturan (juga dibaca oleh isolate background).
class SettingsService {
  static const _key = 'app_settings_v1';

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(_key);
    if (raw == null) return AppSettings();
    try {
      return AppSettings.fromJsonString(raw);
    } catch (_) {
      return AppSettings();
    }
  }

  static Future<void> save(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, s.toJsonString());
  }
}
