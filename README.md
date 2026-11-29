# Absensi Asrama CSU

Aplikasi Flutter (Android) untuk memantau status absensi malam asrama CSU dengan
dukungan multi-link / multi-bed.

- `lib/models/` – `MonitorItem`, `StudentInfo`
- `lib/services/` – penyimpanan (`shared_preferences`), pengecekan headless WebView,
  WorkManager (22:30 & 00:15 UTC+8), notifikasi lokal, izin
- `lib/screens/`, `lib/widgets/` – dashboard, detail WebView, kartu status, form

Build: `flutter pub get && flutter analyze && flutter test && flutter build apk --debug`
(butuh Android SDK). Login Google pertama kali: ketuk kartu → login di WebView; cookie
dipakai bersama oleh pengecekan latar belakang.
