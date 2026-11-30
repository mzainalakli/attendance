import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/app_settings.dart';
import '../models/monitor_item.dart';
import '../models/student_info.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const String channelId = 'absensi_reminder';
  static const int reminderId = 1001;

  static Future<void> init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      channelId,
      'Pengingat Absensi',
      description: 'Pengingat absensi malam asrama yang belum dilakukan',
      importance: Importance.max,
    ));
    _ready = true;
  }

  /// Ringkasan hasil cek: siapa yang belum / sudah absen (dan yang gagal dicek).
  /// Prioritas tinggi; judul memperingatkan jika ada yang belum absen.
  static Future<void> showSummary(
    List<MonitorItem> items, {
    required int utcOffsetMinutes,
  }) async {
    await init();
    final pending = <String>[];
    final done = <String>[];
    final other = <String>[];
    for (final it in items) {
      final name = displayName(it);
      if (it.lastError != null) {
        other.add('$name — ${it.lastError}');
        continue;
      }
      switch (it.lastStatus.state) {
        case AttendanceState.notCheckedIn:
          pending.add(name);
        case AttendanceState.checkedIn:
          done.add(name);
        case AttendanceState.outsideWindow:
          other.add('$name — di luar jam absen');
        case AttendanceState.error:
          other.add('$name — error ${it.lastStatus?.code ?? ''}'.trim());
        case AttendanceState.unknown:
          other.add('$name — status tidak diketahui');
      }
    }

    final local = DateTime.now().toUtc().add(Duration(minutes: utcOffsetMinutes));
    final clock = '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')} '
        '${AppSettings.formatOffset(utcOffsetMinutes)}';

    final title = pending.isNotEmpty
        ? '${pending.length} belum absen ($clock)'
        : done.isNotEmpty
            ? 'Semua sudah absen ($clock)'
            : 'Pengecekan absensi ($clock)';
    final lines = <String>[
      if (pending.isNotEmpty) 'Belum absen: ${pending.join(', ')}',
      if (done.isNotEmpty) 'Sudah absen: ${done.join(', ')}',
      if (other.isNotEmpty) 'Lainnya: ${other.join('; ')}',
    ];
    final body = lines.isEmpty ? 'Tidak ada data aktif.' : lines.join('\n');

    await _plugin.show(
      id: reminderId,
      title: title,
      body: lines.isEmpty ? body : lines.first,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Pengingat Absensi',
          channelDescription:
              'Ringkasan status absensi malam asrama pada jam yang diatur',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }

  static Future<void> showInfo(String title, String body) async {
    await init();
    await _plugin.show(
      id: reminderId + 1,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Pengingat Absensi',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }

  /// "Label (Nama)" bila nama mahasiswa tersedia.
  static String displayName(MonitorItem item) {
    final n = item.lastStatus?.name;
    if (n == null || n.isEmpty) return item.label;
    return '${item.label} ($n)';
  }
}
