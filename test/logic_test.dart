import 'package:csu_attendance/models/monitor_item.dart';
import 'package:csu_attendance/models/student_info.dart';
import 'package:csu_attendance/services/background_service.dart';
import 'package:csu_attendance/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildUrlFromInput: kode bed -> URL GAS, URL penuh tetap', () {
    expect(buildUrlFromInput('X3042-C'), '$kGasBaseUrl?bed=X3042-C');
    expect(buildUrlFromInput(' https://a.b/exec?bed=1 '), 'https://a.b/exec?bed=1');
  });

  test('MonitorItem JSON round-trip', () {
    final item = MonitorItem(
      id: '1',
      label: 'Kamar',
      url: 'u',
      lastStatus: const StudentInfo(
          ok: true, name: 'A', room: 'X3042', bed: 'C', alreadyCheckedIn: false),
      lastCheckedAt: DateTime.utc(2026, 1, 1),
      isEnabled: false,
    );
    final back = MonitorItem.decodeList(MonitorItem.encodeList([item])).single;
    expect(back.label, 'Kamar');
    expect(back.isEnabled, false);
    expect(back.lastStatus?.roomBed, 'X3042-C');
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

  test('delayUntilNextSlot memilih slot 22:30 / 00:15 UTC+8', () {
    // 20:00 TW (12:00 UTC) -> 22:30 TW = 2.5 jam
    expect(delayUntilNextSlot(nowUtc: DateTime.utc(2026, 1, 1, 12)),
        const Duration(hours: 2, minutes: 30));
    // 22:40 TW (14:40 UTC) -> 00:15 TW = 1j35m
    expect(delayUntilNextSlot(nowUtc: DateTime.utc(2026, 1, 1, 14, 40)),
        const Duration(hours: 1, minutes: 35));
    // 00:20 TW (16:20 UTC) -> 22:30 TW = 22j10m
    expect(delayUntilNextSlot(nowUtc: DateTime.utc(2026, 1, 1, 16, 20)),
        const Duration(hours: 22, minutes: 10));
  });

  test('jendela absen 21:00-01:00', () {
    expect(isInAttendanceWindow(DateTime.utc(2026, 1, 1, 21)), true);
    expect(isInAttendanceWindow(DateTime.utc(2026, 1, 1, 0, 30)), true);
    expect(isInAttendanceWindow(DateTime.utc(2026, 1, 1, 1)), false);
    expect(isInAttendanceWindow(DateTime.utc(2026, 1, 1, 15)), false);
  });

  test('compareVersions', () {
    expect(compareVersions('v1.1.0', '1.0.0') > 0, true);
    expect(compareVersions('1.0.0', '1.0.0+5'), 0);
    expect(compareVersions('1.10.0', '1.2.0') > 0, true);
    expect(compareVersions('1.0', '1.0.1') < 0, true);
  });
}
