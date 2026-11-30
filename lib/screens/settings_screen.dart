import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/app_settings.dart';
import '../services/background_service.dart';
import '../services/settings_service.dart';

/// Atur jam notifikasi (boleh lebih dari satu) dan zona waktu.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings? _s;

  @override
  void initState() {
    super.initState();
    SettingsService.load().then((v) {
      if (mounted) setState(() => _s = v);
    });
  }

  Future<void> _update(AppSettings next) async {
    setState(() => _s = next);
    await SettingsService.save(next);
    await BackgroundService.scheduleNext();
  }

  Future<void> _addTime() async {
    final s = _s!;
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      helpText: 'Jam pengecekan (${AppSettings.formatOffset(s.utcOffsetMinutes)})',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    await _update(s.copyWith(times: [...s.times, picked.hour * 60 + picked.minute]));
  }

  String _nextText(AppSettings s) {
    final next = nextSlotUtc(s);
    if (next == null) return s.enabled ? 'Belum ada jam diatur' : 'Notifikasi dimatikan';
    final local = next.add(Duration(minutes: s.utcOffsetMinutes));
    return '${DateFormat('EEE d MMM, HH:mm').format(local)} '
        '${AppSettings.formatOffset(s.utcOffsetMinutes)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Notifikasi')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                SwitchListTile(
                  title: const Text('Notifikasi terjadwal'),
                  subtitle: const Text(
                      'Cek otomatis pada jam di bawah dan kirim ringkasan sudah/belum absen'),
                  value: s.enabled,
                  onChanged: (v) => _update(s.copyWith(enabled: v)),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: DropdownButtonFormField<int>(
                    initialValue: AppSettings.offsetChoices.contains(s.utcOffsetMinutes)
                        ? s.utcOffsetMinutes
                        : AppSettings.defaultUtcOffsetMinutes,
                    decoration: const InputDecoration(
                      labelText: 'Zona waktu',
                      helperText: 'Default GMT+8 (Taiwan)',
                    ),
                    items: [
                      for (final m in AppSettings.offsetChoices)
                        DropdownMenuItem(
                            value: m, child: Text(AppSettings.formatOffset(m))),
                    ],
                    onChanged: (v) {
                      if (v != null) _update(s.copyWith(utcOffsetMinutes: v));
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Jam pengecekan'),
                  subtitle: Text('Berikutnya: ${_nextText(s)}'),
                  trailing: FilledButton.icon(
                    onPressed: _addTime,
                    icon: const Icon(Icons.add_alarm),
                    label: const Text('Tambah'),
                  ),
                ),
                if (s.times.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada jam. Ketuk Tambah untuk menambah jam.'),
                  ),
                for (final t in s.times)
                  ListTile(
                    leading: const Icon(Icons.alarm),
                    title: Text(AppSettings.formatTime(t),
                        style: Theme.of(context).textTheme.titleLarge),
                    subtitle: Text(AppSettings.formatOffset(s.utcOffsetMinutes)),
                    trailing: IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _update(
                          s.copyWith(times: s.times.where((e) => e != t).toList())),
                    ),
                  ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.play_circle_outline),
                  title: const Text('Tes sekarang'),
                  subtitle: const Text('Jalankan pengecekan latar belakang dan kirim notifikasi'),
                  onTap: () async {
                    await BackgroundService.runNow();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Pengecekan dijalankan; notifikasi muncul sebentar lagi.')));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.battery_saver),
                  title: const Text('Izinkan tanpa batasan baterai'),
                  subtitle: const Text(
                      'Disarankan agar notifikasi tepat waktu (Android bisa menunda tugas latar belakang)'),
                  onTap: () => Permission.ignoreBatteryOptimizations.request(),
                ),
              ],
            ),
    );
  }
}
