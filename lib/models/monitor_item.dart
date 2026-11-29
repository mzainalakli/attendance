import 'dart:convert';

import 'student_info.dart';

const String kGasBaseUrl =
    'https://script.google.com/macros/s/AKfycbzPFykUEJzYpTvWdorBd8eeKbcNgg83Kr_e0Ua3hCKpBCcUGV2uRnwqNmCzZbrBHZbgig/exec';
const String kDefaultBed = 'X3042-C';

/// Bentuk URL dari input pengguna: URL lengkap, atau kode bed saja.
String buildUrlFromInput(String input) {
  final t = input.trim();
  if (t.toLowerCase().startsWith('http://') ||
      t.toLowerCase().startsWith('https://')) {
    return t;
  }
  return '$kGasBaseUrl?bed=${Uri.encodeQueryComponent(t)}';
}

class MonitorItem {
  MonitorItem({
    required this.id,
    required this.label,
    required this.url,
    this.lastStatus,
    this.lastCheckedAt,
    this.lastError,
    this.isEnabled = true,
  });

  final String id;
  String label;
  String url;

  /// Cache hasil pengecekan terakhir (JSON `studentInfo`).
  StudentInfo? lastStatus;
  DateTime? lastCheckedAt;

  /// Pesan error pengecekan terakhir (timeout, dsb.); null jika sukses.
  String? lastError;
  bool isEnabled;

  MonitorItem copyWith({
    String? label,
    String? url,
    bool? isEnabled,
  }) =>
      MonitorItem(
        id: id,
        label: label ?? this.label,
        url: url ?? this.url,
        lastStatus: lastStatus,
        lastCheckedAt: lastCheckedAt,
        lastError: lastError,
        isEnabled: isEnabled ?? this.isEnabled,
      );

  factory MonitorItem.fromJson(Map<String, dynamic> j) => MonitorItem(
        id: j['id'] as String,
        label: (j['label'] as String?) ?? '',
        url: j['url'] as String,
        lastStatus: j['lastStatus'] is Map
            ? StudentInfo.fromJson(Map<String, dynamic>.from(j['lastStatus']))
            : null,
        lastCheckedAt: j['lastCheckedAt'] is String
            ? DateTime.tryParse(j['lastCheckedAt'] as String)
            : null,
        lastError: j['lastError'] as String?,
        isEnabled: (j['isEnabled'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'url': url,
        'lastStatus': lastStatus?.toJson(),
        'lastCheckedAt': lastCheckedAt?.toIso8601String(),
        'lastError': lastError,
        'isEnabled': isEnabled,
      };

  static String encodeList(List<MonitorItem> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<MonitorItem> decodeList(String s) {
    final raw = jsonDecode(s) as List;
    return raw
        .map((e) => MonitorItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
