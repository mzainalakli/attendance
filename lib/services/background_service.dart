import 'package:workmanager/workmanager.dart';

import '../models/monitor_item.dart';
import '../models/student_info.dart';
import 'notification_service.dart';
import 'status_checker.dart';
import 'storage_service.dart';

const String kCheckTask = 'csu_attendance_check';
const String _uniqueName = 'csu_attendance_next_check';

/// Jadwal pengecekan malam (waktu Taiwan, UTC+8): jam, menit.
const List<(int, int)> kCheckSlots = [(22, 30), (0, 15)];

/// Rentang jam absen (waktu Taiwan): 21:00 – 01:00.
const int kWindowStartHour = 21;
const int kWindowEndHour = 1;

DateTime _taiwanNow() =>
    DateTime.now().toUtc().add(const Duration(hours: 8));

/// Apakah [tw] (waktu Taiwan) berada dalam 21:00–01:00.
bool isInAttendanceWindow(DateTime tw) =>
    tw.hour >= kWindowStartHour || tw.hour < kWindowEndHour;

/// Selisih waktu sampai slot berikutnya (> 1 menit ke depan).
Duration delayUntilNextSlot({DateTime? nowUtc}) {
  final now = (nowUtc ?? DateTime.now().toUtc());
  final twNow = now.add(const Duration(hours: 8));
  Duration? best;
  for (final (h, m) in kCheckSlots) {
    for (var dayOffset = 0; dayOffset <= 1; dayOffset++) {
      final slot = DateTime.utc(twNow.year, twNow.month, twNow.day + dayOffset, h, m);
      final d = slot.difference(twNow);
      if (d > const Duration(minutes: 1) && (best == null || d < best)) {
        best = d;
      }
    }
  }
  return best ?? const Duration(hours: 1);
}

/// Entry point isolate background (WorkManager).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final force = inputData?['force'] == true;
    try {
      await runBackgroundCheck(force: force);
    } catch (_) {
      // Jangan gagalkan jadwal; lanjut ke slot berikutnya.
    }
    if (!force) await BackgroundService.scheduleNext();
    return true;
  });
}

/// Cek semua item aktif; notifikasi bila ada yang belum absen.
/// Mengembalikan daftar item yang belum absen.
Future<List<MonitorItem>> runBackgroundCheck({bool force = false}) async {
  if (!force && !isInAttendanceWindow(_taiwanNow())) return [];
  final items = await StorageService.load();
  await StatusChecker.checkAll(items);
  final pending = items
      .where((e) =>
          e.isEnabled &&
          e.lastError == null &&
          e.lastStatus.state == AttendanceState.notCheckedIn)
      .toList();
  if (pending.isNotEmpty) {
    await NotificationService.showNotCheckedIn(pending);
  }
  return pending;
}

class BackgroundService {
  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher);
  }

  /// Jadwalkan satu pengecekan pada slot malam berikutnya (22:30 / 00:15 UTC+8).
  /// Setiap eksekusi menjadwalkan ulang slot sesudahnya.
  static Future<void> scheduleNext() async {
    await Workmanager().registerOneOffTask(
      _uniqueName,
      kCheckTask,
      initialDelay: delayUntilNextSlot(),
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  /// Jalankan pengecekan latar belakang sekarang (untuk uji coba).
  static Future<void> runNow() async {
    await Workmanager().registerOneOffTask(
      'csu_attendance_now',
      kCheckTask,
      inputData: {'force': true},
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  static Future<void> cancel() => Workmanager().cancelAll();
}
