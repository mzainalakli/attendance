import 'dart:collection';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// User-Agent Chrome Android standar agar login Google tidak diblokir.
const String kChromeUserAgent =
    'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

const String kStudentInfoHandler = 'studentInfoFound';

/// Pengaturan WebView yang dipakai bersama oleh WebView headless (cek status)
/// dan WebView interaktif (detail / login / absen).
InAppWebViewSettings buildWebSettings() => InAppWebViewSettings(
      javaScriptEnabled: true,
      javaScriptCanOpenWindowsAutomatically: true,
      userAgent: kChromeUserAgent,
      thirdPartyCookiesEnabled: true,
      domStorageEnabled: true,
      databaseEnabled: true,
      geolocationEnabled: true,
      mediaPlaybackRequiresUserGesture: false,
      allowsInlineMediaPlayback: true,
      supportMultipleWindows: false,
      useWideViewPort: true,
      // Halaman GAS ditampilkan di dalam iframe lintas-origin; izinkan konten
      // campuran agar tidak terblokir.
      mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
    );

/// Script yang disuntik ke SEMUA frame (termasuk iframe sandbox GAS
/// `*.googleusercontent.com`, yang tidak bisa diakses dari frame utama).
/// Ia menunggu variabel global `studentInfo` terisi lalu mengirimnya ke Flutter.
final UserScript studentInfoUserScript = UserScript(
  source: '''
(function () {
  var tries = 0;
  var timer = setInterval(function () {
    tries++;
    try {
      if (typeof studentInfo !== 'undefined' && studentInfo !== null) {
        clearInterval(timer);
        if (window.flutter_inappwebview && window.flutter_inappwebview.callHandler) {
          window.flutter_inappwebview.callHandler(
            '$kStudentInfoHandler', JSON.stringify(studentInfo));
        }
      }
    } catch (e) {}
    if (tries > 80) clearInterval(timer);
  }, 400);
})();
''',
  injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
  forMainFrameOnly: false,
);

UnmodifiableListView<UserScript> get studentInfoUserScripts =>
    UnmodifiableListView<UserScript>([studentInfoUserScript]);

/// Izinkan GPS untuk WebView (izin OS sudah diminta via permission_handler).
Future<GeolocationPermissionShowPromptResponse?> onGeoPrompt(
  InAppWebViewController controller,
  String origin,
) async {
  return GeolocationPermissionShowPromptResponse(
    origin: origin,
    allow: true,
    retain: true,
  );
}

/// Izinkan kamera/mikrofon yang diminta halaman (selfie).
Future<PermissionResponse?> onWebPermissionRequest(
  InAppWebViewController controller,
  PermissionRequest request,
) async {
  return PermissionResponse(
    resources: request.resources,
    action: PermissionResponseAction.GRANT,
  );
}
