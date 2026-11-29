import 'dart:async';
import 'dart:convert';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../models/monitor_item.dart';
import '../models/student_info.dart';
import 'storage_service.dart';
import 'web_config.dart';

class CheckResult {
  const CheckResult({this.info, this.error});
  final StudentInfo? info;
  final String? error;
  bool get success => info != null;
}

/// Mengecek status absensi lewat `HeadlessInAppWebView`.
///
/// Cookie sesi Google disimpan oleh CookieManager WebView Android (bersama
/// untuk semua WebView di aplikasi), sehingga login yang dilakukan di WebView
/// interaktif otomatis terbawa ke pengecekan headless.
class StatusChecker {
  static const Duration timeout = Duration(seconds: 15);
  static const Duration _pollEvery = Duration(milliseconds: 500);

  static const String _readJs = '''
(function(){
  try {
    if (typeof studentInfo !== 'undefined' && studentInfo !== null) {
      return JSON.stringify(studentInfo);
    }
  } catch (e) {}
  return null;
})()
''';

  /// Cek satu URL. Tidak pernah melempar exception.
  static Future<CheckResult> checkUrl(String url) async {
    final found = Completer<String>();
    HeadlessInAppWebView? web;
    InAppWebViewController? controller;
    String? lastUrl;
    String? loadError;

    try {
      web = HeadlessInAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(url)),
        initialSettings: buildWebSettings(),
        initialUserScripts: studentInfoUserScripts,
        onWebViewCreated: (c) {
          controller = c;
          c.addJavaScriptHandler(
            handlerName: kStudentInfoHandler,
            callback: (args) {
              if (args.isNotEmpty && !found.isCompleted) {
                found.complete(args.first.toString());
              }
              return null;
            },
          );
        },
        onLoadStop: (c, u) => lastUrl = u?.toString(),
        onReceivedError: (c, req, err) {
          if (req.isForMainFrame ?? false) loadError = err.description;
        },
        onGeolocationPermissionsShowPrompt: onGeoPrompt,
        onPermissionRequest: onWebPermissionRequest,
      );
      await web.run();

      final deadline = DateTime.now().add(timeout);
      while (!found.isCompleted && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(_pollEvery);
        final c = controller;
        if (c == null) continue;
        try {
          final r = await c.evaluateJavascript(source: _readJs);
          if (r is String && r.isNotEmpty && r != 'null' && !found.isCompleted) {
            found.complete(r);
          }
          lastUrl = (await c.getUrl())?.toString() ?? lastUrl;
        } catch (_) {
          // Halaman belum siap; lanjut polling.
        }
      }

      if (!found.isCompleted) {
        if (lastUrl != null && lastUrl!.contains('accounts.google.com')) {
          return const CheckResult(error: 'Perlu login Google');
        }
        if (loadError != null) return CheckResult(error: loadError);
        return const CheckResult(error: 'Timeout (studentInfo tidak ditemukan)');
      }

      var decoded = jsonDecode(await found.future);
      // Jika halaman sudah menyimpan studentInfo sebagai string JSON.
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is! Map) {
        return const CheckResult(error: 'Format studentInfo tidak dikenal');
      }
      return CheckResult(
        info: StudentInfo.fromJson(Map<String, dynamic>.from(decoded)),
      );
    } catch (e) {
      return CheckResult(error: 'Gagal: $e');
    } finally {
      try {
        await web?.dispose();
      } catch (_) {}
    }
  }

  /// Cek satu item dan kembalikan salinan yang sudah diperbarui.
  static Future<MonitorItem> checkItem(MonitorItem item) async {
    final r = await checkUrl(item.url);
    if (r.success) {
      item.lastStatus = r.info;
      item.lastError = null;
    } else {
      item.lastError = r.error;
      // Pertahankan lastStatus lama sebagai cache; UI menampilkan error.
    }
    item.lastCheckedAt = DateTime.now();
    return item;
  }

  /// Cek item aktif satu per satu (antrean). [onProgress] dipanggil sebelum
  /// dan sesudah tiap item.
  static Future<List<MonitorItem>> checkAll(
    List<MonitorItem> items, {
    void Function(MonitorItem item, bool running)? onProgress,
    bool persist = true,
  }) async {
    for (final item in items.where((e) => e.isEnabled)) {
      onProgress?.call(item, true);
      await checkItem(item);
      if (persist) await StorageService.updateItem(item);
      onProgress?.call(item, false);
    }
    return items;
  }
}
