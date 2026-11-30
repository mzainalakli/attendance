import 'package:csu_attendance/models/app_settings.dart';
import 'package:csu_attendance/models/monitor_item.dart';
import 'package:csu_attendance/models/student_info.dart';
import 'package:csu_attendance/services/background_service.dart';
import 'package:csu_attendance/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildUrlFromInput: kode bed -> URL GAS, URL penuh tetap', () {
    expect(buildUrlFromInput('A1234-B'), '$kGasBaseUrl?bed=A1234-B');
    expect(buildUrlFromInput(' https://a.b/exec?bed=1 '), 'https://a.b/exec?bed=1');
  });

  test('MonitorItem JSON round-trip', () {
    final item = MonitorItem(
      id: '1',
      label: 'Kamar',
      url: 'u',
      lastStatus: const StudentInfo(
          ok: true, name: 'A', room: 'A1234', bed: 'C', alreadyCheckedIn: false),
      lastCheckedAt: DateTime.utc(2026, 1, 1),
      isEnabled: false,
    );
    final back = MonitorItem.decodeList(MonitorItem.encodeList([item])).single;
    expect(back.label, 'Kamar');
    expect(back.isEnabled, false);
    expect(back.lastStatus?.roomBed, 'A1234-C');
    expect(back.lastStatus.state, AttendanceState.notCheckedIn);
  });

  test('status mapping', () {
    expect(const StudentInfo(ok: true, alreadyCheckedIn: true).state,
        AttendanceState.checkedIn);
    expect(
        const StudentInfo(ok: true, alreadyCheckedIn: false, withinWindow: false)
            .state,
        AttendanceState.outsideWindow);
    expect(const StudentInfo(ok: false, code: 'NEED_LOGIN').state,
        AttendanceState.error);
    expect(StudentInfo.fromJson({'ok': true, 'alreadyCheckedIn': 'false'}).state,
        AttendanceState.notCheckedIn);
  });

  test('nextSlot: banyak jam, zona GMT+8 (default)', () {
    final st = AppSettings(); // 22:30 & 00:15 GMT+8
    expect(delayUntilNextSlot(st, nowUtc: DateTime.utc(2026, 1, 1, 12)),
        const Duration(hours: 2, minutes: 30));
    expect(delayUntilNextSlot(st, nowUtc: DateTime.utc(2026, 1, 1, 14, 40)),
        const Duration(hours: 1, minutes: 35));
    expect(delayUntilNextSlot(st, nowUtc: DateTime.utc(2026, 1, 1, 16, 20)),
        const Duration(hours: 22, minutes: 10));
  });

  test('nextSlot: jam 08:00 dan 10:00 dengan GMT+7', () {
    final st = AppSettings(times: [8 * 60, 10 * 60], utcOffsetMinutes: 7 * 60);
    // 07:30 lokal (00:30 UTC) -> 08:00 lokal = 30 menit
    expect(delayUntilNextSlot(st, nowUtc: DateTime.utc(2026, 1, 1, 0, 30)),
        const Duration(minutes: 30));
    // 08:00 pas -> berikutnya 10:00 (2 jam)
    expect(delayUntilNextSlot(st, nowUtc: DateTime.utc(2026, 1, 1, 1, 0)),
        const Duration(hours: 2));
    // 10:30 lokal -> 08:00 besok (21j30m)
    expect(delayUntilNextSlot(st, nowUtc: DateTime.utc(2026, 1, 1, 3, 30)),
        const Duration(hours: 21, minutes: 30));
  });

  test('nextSlot: zona negatif & setengah jam', () {
    final st = AppSettings(times: [9 * 60], utcOffsetMinutes: -5 * 60);
    expect(delayUntilNextSlot(st, nowUtc: DateTime.utc(2026, 1, 1, 13, 0)),
        const Duration(hours: 1)); // 08:00 lokal -> 09:00
    final st2 = AppSettings(times: [8 * 60], utcOffsetMinutes: 330);
    expect(delayUntilNextSlot(st2, nowUtc: DateTime.utc(2026, 1, 1, 2, 0)),
        const Duration(minutes: 30)); // 07:30 lokal
  });

  test('nextSlot: dimatikan / tanpa jam -> null', () {
    expect(nextSlotUtc(AppSettings(enabled: false)), isNull);
    expect(nextSlotUtc(AppSettings(times: [])), isNull);
  });

  test('AppSettings: default, normalisasi, JSON, format', () {
    final d = AppSettings();
    expect(d.utcOffsetMinutes, 480);
    expect(d.times, [15, 22 * 60 + 30]);
    final r = AppSettings.fromJsonString(
        AppSettings(times: [600, 480, 600], utcOffsetMinutes: -300).toJsonString());
    expect(r.times, [480, 600]);
    expect(r.utcOffsetMinutes, -300);
    expect(AppSettings.formatOffset(480), 'GMT+8');
    expect(AppSettings.formatOffset(330), 'GMT+5:30');
    expect(AppSettings.formatOffset(-300), 'GMT-5');
    expect(AppSettings.formatTime(15), '00:15');
  });

  test('compareVersions', () {
    expect(compareVersions('v1.1.0', '1.0.0') > 0, true);
    expect(compareVersions('1.0.0', '1.0.0+5'), 0);
    expect(compareVersions('1.10.0', '1.2.0') > 0, true);
    expect(compareVersions('1.0', '1.0.1') < 0, true);
  });
}
