import 'package:workmanager/workmanager.dart';

import '../models/app_settings.dart';
import 'notification_service.dart';
import 'settings_service.dart';
import 'status_checker.dart';
import 'storage_service.dart';

const String kCheckTask = 'csu_attendance_check';
const String _uniqueName = 'csu_attendance_next_check';

/// Waktu slot berikutnya (UTC), atau null jika tidak ada jam / dimatikan.
/// Slot dihitung sebagai jam dinding pada zona waktu [AppSettings.utcOffsetMinutes].
DateTime? nextSlotUtc(AppSettings s, {DateTime? nowUtc}) {
  if (!s.enabled || s.times.isEmpty) return null;
  final now = nowUtc ?? DateTime.now().toUtc();
  final offset = Duration(minutes: s.utcOffsetMinutes);
  final local = now.add(offset); // jam dinding di zona terpilih (berlabel UTC)
  DateTime? best;
  for (var day = 0; day <= 1; day++) {
    for (final t in s.times) {
      final slotLocal =
          DateTime.utc(local.year, local.month, local.day + day, t ~/ 60, t % 60);
      final slotUtc = slotLocal.subtract(offset);
      if (slotUtc.difference(now) > const Duration(minutes: 1) &&
          (best == null || slotUtc.isBefore(best))) {
        best = slotUtc;
      }
    }
  }
  return best;
}

/// Selisih waktu sampai slot berikutnya (null bila tidak ada).
Duration? delayUntilNextSlot(AppSettings s, {DateTime? nowUtc}) {
  final next = nextSlotUtc(s, nowUtc: nowUtc);
  if (next == null) return null;
  return next.difference(nowUtc ?? DateTime.now().toUtc());
}

/// Entry point isolate background (WorkManager).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final manual = inputData?['manual'] == true;
    try {
      await runBackgroundCheck();
    } catch (_) {
      // Jangan gagalkan jadwal; lanjut ke slot berikutnya.
    }
    if (!manual) await BackgroundService.scheduleNext();
    return true;
  });
}

/// Cek semua item aktif lalu tampilkan ringkasan (sudah / belum absen).
Future<void> runBackgroundCheck() async {
  final items = await StorageService.load();
  if (!items.any((e) => e.isEnabled)) return;
  await StatusChecker.checkAll(items);
  final settings = await SettingsService.load();
  await NotificationService.showSummary(
    items.where((e) => e.isEnabled).toList(),
    utcOffsetMinutes: settings.utcOffsetMinutes,
  );
}

class BackgroundService {
  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher);
  }

  /// Jadwalkan pengecekan pada jam berikutnya sesuai pengaturan; setiap
  /// eksekusi menjadwalkan ulang slot sesudahnya. Dipanggil lagi setiap
  /// pengaturan berubah (menggantikan jadwal lama).
  static Future<void> scheduleNext() async {
    final s = await SettingsService.load();
    final delay = delayUntilNextSlot(s);
    if (delay == null) {
      await Workmanager().cancelByUniqueName(_uniqueName);
      return;
    }
    await Workmanager().registerOneOffTask(
      _uniqueName,
      kCheckTask,
      initialDelay: delay,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  /// Jalankan pengecekan latar belakang sekarang (uji coba).
  static Future<void> runNow() async {
    await Workmanager().registerOneOffTask(
      'csu_attendance_now',
      kCheckTask,
      inputData: {'manual': true},
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }
}
