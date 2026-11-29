import 'package:material_ui/material_ui.dart';

import '../models/monitor_item.dart';
import '../models/student_info.dart';
import '../services/background_service.dart';
import '../services/notification_service.dart';
import '../services/permission_service.dart';
import '../services/status_checker.dart';
import '../services/update_service.dart';
import '../services/storage_service.dart';
import '../widgets/item_form_dialog.dart';
import '../widgets/status_card.dart';
import '../widgets/update_dialog.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<MonitorItem> _items = [];
  final Set<String> _checking = {};
  bool _loading = true;
  bool _refreshingAll = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final items = await StorageService.load();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
    await PermissionService.requestAll();
    await NotificationService.init();
    await BackgroundService.scheduleNext();
    if (mounted) {
      _checkUpdate(silent: true);
      _refreshAll();
    }
  }

  Future<void> _checkUpdate({bool silent = false}) async {
    try {
      final info = await UpdateService.checkLatest();
      if (!mounted) return;
      if (info.isNewer) {
        await showUpdateDialog(context, info);
      } else if (!silent) {
        _snack('Sudah versi terbaru (v${info.currentVersion}).');
      }
    } catch (e) {
      if (!silent) _snack('Gagal cek pembaruan: $e');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _persist() => StorageService.save(_items);

  Future<void> _refreshAll() async {
    if (_refreshingAll) return;
    setState(() => _refreshingAll = true);
    await StatusChecker.checkAll(
      _items,
      persist: false,
      onProgress: (item, running) {
        if (!mounted) return;
        setState(() => running ? _checking.add(item.id) : _checking.remove(item.id));
      },
    );
    await _persist();
    if (!mounted) return;
    setState(() => _refreshingAll = false);
  }

  Future<void> _refreshOne(MonitorItem item) async {
    if (_checking.contains(item.id)) return;
    setState(() => _checking.add(item.id));
    await StatusChecker.checkItem(item);
    await _persist();
    if (!mounted) return;
    setState(() => _checking.remove(item.id));
  }

  Future<void> _add() async {
    final r = await showItemFormDialog(context);
    if (r == null) return;
    final item =
        MonitorItem(id: StorageService.newId(), label: r.label, url: r.url);
    setState(() => _items.add(item));
    await _persist();
    _refreshOne(item);
  }

  Future<void> _edit(MonitorItem item) async {
    final r = await showItemFormDialog(context, initial: item);
    if (r == null) return;
    final urlChanged = r.url != item.url;
    setState(() {
      item.label = r.label;
      item.url = r.url;
      if (urlChanged) {
        item.lastStatus = null;
        item.lastError = null;
        item.lastCheckedAt = null;
      }
    });
    await _persist();
    if (urlChanged) _refreshOne(item);
  }

  Future<void> _toggle(MonitorItem item, bool v) async {
    setState(() => item.isEnabled = v);
    await _persist();
  }

  Future<void> _delete(MonitorItem item) async {
    final index = _items.indexOf(item);
    setState(() => _items.remove(item));
    await _persist();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"${item.label}" dihapus'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () async {
            setState(() => _items.insert(index.clamp(0, _items.length), item));
            await _persist();
          },
        ),
      ));
  }

  Future<void> _open(MonitorItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => DetailScreen(item: item)),
    );
    // Setelah login/absen, perbarui status item ini.
    if (mounted) _refreshOne(item);
  }

  Future<void> _testBackground() async {
    await BackgroundService.runNow();
    _snack('Pengecekan latar belakang dijalankan; notifikasi muncul jika ada yang belum absen.');
  }

  Future<void> _testNotification() async {
    final pending = _items
        .where((e) => e.lastStatus.state == AttendanceState.notCheckedIn)
        .toList();
    if (pending.isEmpty) {
      await NotificationService.showInfo(
          'Tes notifikasi', 'Notifikasi berfungsi. Semua sudah absen / belum dicek.');
    } else {
      await NotificationService.showNotCheckedIn(pending);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _items
        .where((e) =>
            e.isEnabled &&
            e.lastError == null &&
            e.lastStatus.state == AttendanceState.notCheckedIn)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Absensi Asrama CSU'),
        actions: [
          IconButton(
            tooltip: 'Refresh Semua',
            icon: _refreshingAll
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            onPressed: _refreshingAll ? null : _refreshAll,
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'notif') _testNotification();
              if (v == 'bg') _testBackground();
              if (v == 'perm') PermissionService.requestAll();
              if (v == 'update') _checkUpdate();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'notif', child: Text('Tes notifikasi')),
              PopupMenuItem(
                  value: 'bg', child: Text('Jalankan cek latar belakang')),
              PopupMenuItem(value: 'perm', child: Text('Minta izin ulang')),
              PopupMenuItem(value: 'update', child: Text('Cek pembaruan')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        tooltip: 'Tambah Data',
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (pendingCount > 0)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFFFE0B2),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('$pendingCount belum absen',
                        style: const TextStyle(
                            color: Color(0xFFE65100),
                            fontWeight: FontWeight.bold)),
                  ),
                Expanded(
                  child: _items.isEmpty
                      ? const Center(
                          child: Text('Belum ada data. Ketuk + untuk menambah.'))
                      : RefreshIndicator(
                          onRefresh: _refreshAll,
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 88, top: 6),
                            itemCount: _items.length,
                            itemBuilder: (context, i) {
                              final item = _items[i];
                              return Dismissible(
                                key: ValueKey(item.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 24),
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.delete,
                                      color: Colors.white),
                                ),
                                onDismissed: (_) => _delete(item),
                                child: StatusCard(
                                  item: item,
                                  isChecking: _checking.contains(item.id),
                                  onTap: () => _open(item),
                                  onEdit: () => _edit(item),
                                  onToggle: (v) => _toggle(item, v),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}
