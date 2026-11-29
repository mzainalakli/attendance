import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Minta izin lokasi, kamera, dan notifikasi (dipanggil saat pertama jalan).
  static Future<Map<Permission, PermissionStatus>> requestAll() async {
    return [
      Permission.locationWhenInUse,
      Permission.camera,
      Permission.notification,
    ].request();
  }
}
