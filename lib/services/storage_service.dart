import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/monitor_item.dart';

/// Penyimpanan persisten daftar [MonitorItem] (JSON string di SharedPreferences).
///
/// Dipakai juga oleh isolate background, jadi setiap operasi memuat ulang
/// data dari disk (`reload`) agar tidak membaca cache usang.
class StorageService {
  static const _key = 'monitor_items_v1';
  static const _uuid = Uuid();

  static Future<List<MonitorItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final defaults = [
        MonitorItem(
          id: _uuid.v4(),
          label: 'Kamar Saya',
          url: buildUrlFromInput(kDefaultBed),
        ),
      ];
      await save(defaults);
      return defaults;
    }
    try {
      return MonitorItem.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<MonitorItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, MonitorItem.encodeList(items));
  }

  /// Perbarui satu item (hasil cek) tanpa menimpa perubahan lain dari UI.
  static Future<void> updateItem(MonitorItem updated) async {
    final items = await load();
    final i = items.indexWhere((e) => e.id == updated.id);
    if (i < 0) return;
    items[i] = updated;
    await save(items);
  }

  static String newId() => _uuid.v4();
}
