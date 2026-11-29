import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/monitor_item.dart';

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

  /// Tampilkan notifikasi prioritas tinggi berisi daftar yang belum absen.
  static Future<void> showNotCheckedIn(List<MonitorItem> pending) async {
    await init();
    final names = pending.map(displayName).toList();
    final body = names.length == 1
        ? '${names.first} belum absen malam!'
        : 'Belum absen: ${names.join(', ')}';
    await _plugin.show(
      id: reminderId,
      title: 'Segera absen malam asrama',
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Pengingat Absensi',
          channelDescription:
              'Pengingat absensi malam asrama yang belum dilakukan',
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
