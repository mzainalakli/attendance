import 'dart:convert';

/// Pengaturan notifikasi terjadwal.
class AppSettings {
  AppSettings({
    List<int>? times,
    this.utcOffsetMinutes = defaultUtcOffsetMinutes,
    this.enabled = true,
  }) : times = _normalize(times ?? defaultTimes);

  /// Default: GMT+8 (Taiwan).
  static const int defaultUtcOffsetMinutes = 8 * 60;

  /// Menit sejak 00:00: 22:30 dan 00:15.
  static const List<int> defaultTimes = [22 * 60 + 30, 15];

  /// Jam pengecekan, menit sejak tengah malam, terurut & unik.
  final List<int> times;

  /// Selisih zona waktu terhadap UTC dalam menit (GMT+8 = 480).
  final int utcOffsetMinutes;
  final bool enabled;

  static List<int> _normalize(List<int> t) =>
      (t.where((e) => e >= 0 && e < 1440).toSet().toList()..sort());

  AppSettings copyWith({List<int>? times, int? utcOffsetMinutes, bool? enabled}) =>
      AppSettings(
        times: times ?? this.times,
        utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
        enabled: enabled ?? this.enabled,
      );

  String toJsonString() => jsonEncode({
        'times': times,
        'utcOffsetMinutes': utcOffsetMinutes,
        'enabled': enabled,
      });

  factory AppSettings.fromJsonString(String s) {
    final j = jsonDecode(s) as Map<String, dynamic>;
    return AppSettings(
      times: (j['times'] as List?)?.map((e) => (e as num).toInt()).toList(),
      utcOffsetMinutes:
          (j['utcOffsetMinutes'] as num?)?.toInt() ?? defaultUtcOffsetMinutes,
      enabled: (j['enabled'] as bool?) ?? true,
    );
  }

  /// 22:30
  static String formatTime(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  /// GMT+8, GMT+5:30, GMT-5, GMT+0
  static String formatOffset(int minutes) {
    final sign = minutes < 0 ? '-' : '+';
    final a = minutes.abs();
    final h = a ~/ 60, m = a % 60;
    return 'GMT$sign$h${m == 0 ? '' : ':${m.toString().padLeft(2, '0')}'}';
  }

  /// Pilihan zona waktu: GMT-12 … GMT+14 (langkah 30 menit) + +5:45, +8:45, +12:45.
  static List<int> get offsetChoices {
    final s = <int>{for (var m = -720; m <= 840; m += 30) m, 345, 525, 765};
    return s.toList()..sort();
  }
}
