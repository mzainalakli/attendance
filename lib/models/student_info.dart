/// Hasil ekstraksi variabel `studentInfo` dari halaman GAS absensi.
class StudentInfo {
  const StudentInfo({
    this.ok,
    this.name,
    this.room,
    this.bed,
    this.alreadyCheckedIn,
    this.withinWindow,
    this.serverTime,
    this.gpsExempt,
    this.returnPending,
    this.earlyAvailable,
    this.code,
  });

  final bool? ok;
  final String? name;
  final String? room;
  final String? bed;
  final bool? alreadyCheckedIn;
  final bool? withinWindow;
  final String? serverTime;
  final bool? gpsExempt;
  final bool? returnPending;
  final bool? earlyAvailable;
  final String? code;

  static bool? _b(dynamic v) {
    if (v is bool) return v;
    if (v is String) {
      final s = v.toLowerCase();
      if (s == 'true') return true;
      if (s == 'false') return false;
    }
    return null;
  }

  static String? _s(dynamic v) => v?.toString();

  factory StudentInfo.fromJson(Map<String, dynamic> j) => StudentInfo(
        ok: _b(j['ok']),
        name: _s(j['name']),
        room: _s(j['room']),
        bed: _s(j['bed']),
        alreadyCheckedIn: _b(j['alreadyCheckedIn']),
        withinWindow: _b(j['withinWindow']),
        serverTime: _s(j['serverTime']),
        gpsExempt: _b(j['gpsExempt']),
        returnPending: _b(j['returnPending']),
        earlyAvailable: _b(j['earlyAvailable']),
        code: _s(j['code']),
      );

  Map<String, dynamic> toJson() => {
        'ok': ok,
        'name': name,
        'room': room,
        'bed': bed,
        'alreadyCheckedIn': alreadyCheckedIn,
        'withinWindow': withinWindow,
        'serverTime': serverTime,
        'gpsExempt': gpsExempt,
        'returnPending': returnPending,
        'earlyAvailable': earlyAvailable,
        'code': code,
      };

  /// "Kamar-Bed", mis. "X3042-C".
  String get roomBed {
    final r = room ?? '';
    final b = bed ?? '';
    if (r.isEmpty && b.isEmpty) return '-';
    if (r.isEmpty) return b;
    if (b.isEmpty) return r;
    return '$r-$b';
  }
}

/// Status ringkas untuk UI & notifikasi.
enum AttendanceState { checkedIn, notCheckedIn, outsideWindow, error, unknown }

extension StudentInfoState on StudentInfo? {
  AttendanceState get state {
    final s = this;
    if (s == null) return AttendanceState.unknown;
    if (s.ok == false || (s.code != null && s.code!.isNotEmpty && s.ok != true)) {
      return AttendanceState.error;
    }
    if (s.alreadyCheckedIn == true) return AttendanceState.checkedIn;
    if (s.withinWindow == false) return AttendanceState.outsideWindow;
    if (s.alreadyCheckedIn == false) return AttendanceState.notCheckedIn;
    return AttendanceState.unknown;
  }
}
