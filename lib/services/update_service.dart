import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

/// Repo GitHub tempat APK dirilis (GitHub Releases).
const String kUpdateRepo = 'mzainalakli/attendance';

class UpdateInfo {
  const UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.tag,
    required this.notes,
    required this.apkUrl,
    required this.sizeBytes,
    required this.pageUrl,
  });

  final String currentVersion;
  final String latestVersion;
  final String tag;
  final String notes;
  final String? apkUrl;
  final int? sizeBytes;
  final String pageUrl;

  bool get isNewer => compareVersions(latestVersion, currentVersion) > 0;
  bool get canInstall => apkUrl != null;
}

/// Membandingkan versi "1.2.3" (abaikan awalan "v" dan sufiks "+build").
int compareVersions(String a, String b) {
  List<int> parse(String v) {
    var s = v.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    s = s.split('+').first.split('-').first;
    return s.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  }

  final pa = parse(a), pb = parse(b);
  final n = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < n; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

class UpdateService {
  /// Ambil rilis terbaru; lempar exception jika jaringan/API gagal.
  static Future<UpdateInfo> checkLatest() async {
    final current = (await PackageInfo.fromPlatform()).version;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client
          .getUrl(Uri.parse('https://api.github.com/repos/$kUpdateRepo/releases/latest'))
          .timeout(const Duration(seconds: 15));
      req.headers
        ..set('Accept', 'application/vnd.github+json')
        ..set('User-Agent', 'absensi-csu-app');
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode == 404) {
        throw const HttpException('Belum ada rilis');
      }
      if (res.statusCode != 200) {
        throw HttpException('GitHub HTTP ${res.statusCode}');
      }
      final j = jsonDecode(body) as Map<String, dynamic>;
      final tag = (j['tag_name'] as String?) ?? '';
      String? apkUrl;
      int? size;
      for (final a in (j['assets'] as List? ?? const [])) {
        final m = a as Map<String, dynamic>;
        if ((m['name'] as String? ?? '').toLowerCase().endsWith('.apk')) {
          apkUrl = m['browser_download_url'] as String?;
          size = m['size'] as int?;
          break;
        }
      }
      return UpdateInfo(
        currentVersion: current,
        latestVersion: tag.replaceFirst(RegExp(r'^[vV]'), ''),
        tag: tag,
        notes: (j['body'] as String?) ?? '',
        apkUrl: apkUrl,
        sizeBytes: size,
        pageUrl: (j['html_url'] as String?) ??
            'https://github.com/$kUpdateRepo/releases',
      );
    } finally {
      client.close(force: true);
    }
  }
}
