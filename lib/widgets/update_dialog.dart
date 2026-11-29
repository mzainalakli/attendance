import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ota_update/ota_update.dart';

import '../services/update_service.dart';

/// Dialog pembaruan: tampilkan catatan rilis, unduh APK, lalu buka installer.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(info: info),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.info});
  final UpdateInfo info;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  StreamSubscription<OtaEvent>? _sub;
  bool _busy = false;
  double? _progress;
  String? _status;
  String? _error;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _start() {
    final url = widget.info.apkUrl;
    if (url == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Mengunduh…';
    });
    try {
      _sub = OtaUpdate()
          .execute(url, destinationFilename: 'absensi-csu-update.apk')
          .listen((e) {
        if (!mounted) return;
        setState(() {
          switch (e.status) {
            case OtaStatus.DOWNLOADING:
              final p = int.tryParse(e.value ?? '');
              _progress = p == null ? null : p / 100;
              _status = 'Mengunduh… ${e.value ?? ''}%';
            case OtaStatus.INSTALLING:
              _progress = 1;
              _status = 'Membuka installer…';
            case OtaStatus.INSTALLATION_DONE:
              _status = 'Selesai';
            default:
              _busy = false;
              _error = 'Gagal (${e.status.name}${e.value != null ? ': ${e.value}' : ''})';
          }
        });
      }, onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = 'Gagal: $e';
        });
      });
    } catch (e) {
      setState(() {
        _busy = false;
        _error = 'Gagal: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final mb = info.sizeBytes == null
        ? ''
        : ' (${(info.sizeBytes! / 1048576).toStringAsFixed(1)} MB)';
    return AlertDialog(
      title: const Text('Pembaruan tersedia'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Versi ${info.currentVersion} → ${info.latestVersion}$mb'),
            if (info.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(info.notes.trim(),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            if (_busy) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 6),
              Text(_status ?? ''),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (!info.canInstall) ...[
              const SizedBox(height: 12),
              const Text('Rilis ini tidak memiliki file APK.'),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_busy ? 'Tutup' : 'Nanti'),
        ),
        FilledButton(
          onPressed: (_busy || !info.canInstall) ? null : _start,
          child: const Text('Perbarui'),
        ),
      ],
    );
  }
}
